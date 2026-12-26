/// The tree construction stage of the WHATWG HTML parser
/// (https://html.spec.whatwg.org/multipage/parsing.html#tree-construction).
///
/// It reads tokens from an ``HTMLTokenizer`` it owns and says what to do to the tree as a
/// stream of ``HTMLTreeEvent`` values, one per call to ``nextEvent()``:
///
///     var builder = HTMLTreeBuilder("<p>Hello")
///     while let event = builder.nextEvent() {
///       // .createElement(1, html), .insert(1, into: document), ..., .finish
///     }
///
/// The builder never touches a DOM. It keeps only what its own algorithms read (the stack of
/// open elements, the list of active formatting elements, the insertion modes) and the
/// consumer applies the events to whatever tree it has.
///
/// The builder reads a token only when it has no event left to hand out, so a consumer that
/// stops at ``HTMLTreeEvent/runScript(_:)`` has stopped the parser right after the
/// `</script>` end tag.
public struct HTMLTreeBuilder: Sendable {
  var tokenizer: HTMLTokenizer

  /// Whether scripting is enabled, which decides how `<noscript>` is parsed.
  public let isScriptingEnabled: Bool

  /// Whether the document is an iframe srcdoc document
  /// (https://html.spec.whatwg.org/multipage/iframe-embed-object.html#an-iframe-srcdoc-document),
  /// which is never put in quirks or limited-quirks mode and needs no DOCTYPE.
  public let isIframeSrcdoc: Bool

  /// The parser sanitizer configuration, or `nil` when the parser does not sanitize.
  let sanitizer: (any HTMLSanitizerConfiguration)?

  /// The insertion target redirection map
  /// (https://html.spec.whatwg.org/multipage/parsing.html#insertion-target-redirection-map):
  /// where what is parsed inside an element that was replaced with its children goes instead.
  var redirections: [HTMLNodeID: HTMLInsertionPoint] = [:]

  // A second cursor over the tokenizer's input, for positions. Start tags and tree
  // construction's parse errors are located in input order, so it only walks the input once.
  var locator: InputStream

  /// The context element when parsing a fragment.
  var fragmentContext: OpenElement?

  var mode = InsertionMode.initial
  var originalMode = InsertionMode.initial
  var templateModes: [InsertionMode] = []
  var openElements: [OpenElement] = []
  var activeFormattingElements: [FormattingEntry] = []
  var headElement: OpenElement?
  var formElementID: HTMLNodeID?
  var isFramesetOK = true
  var isFosterParentingEnabled = false
  var documentMode = HTMLDocumentMode.noQuirks
  var pendingText: PendingText?
  var pendingTableCharacters: [Unicode.Scalar] = []
  var shouldIgnoreNextLineFeed = false
  var isSelfClosingFlagAcknowledged = false
  var parseErrors: [HTMLParseError] = []
  var nextNodeIDValue = 1

  // One token can produce several events; they wait here to be handed out.
  var pendingEvents: [HTMLTreeEvent] = []
  var nextPendingEventIndex = 0
  var isFinished = false

  /// Creates a builder for `text`, which is the whole document, already decoded. With a
  /// `sanitizer`, what it does not allow is left out of the tree as it is built.
  public init(
    _ text: String,
    isScriptingEnabled: Bool = false,
    isIframeSrcdoc: Bool = false,
    sanitizer: (any HTMLSanitizerConfiguration)? = nil
  ) {
    tokenizer = HTMLTokenizer(text)
    locator = tokenizer.input
    self.isScriptingEnabled = isScriptingEnabled
    self.isIframeSrcdoc = isIframeSrcdoc
    self.sanitizer = sanitizer
  }

  /// Returns the next event, or `nil` once ``HTMLTreeEvent/finish`` has been returned.
  public mutating func nextEvent() -> HTMLTreeEvent? {
    while nextPendingEventIndex == pendingEvents.count {
      if isFinished { return nil }
      pendingEvents.removeAll(keepingCapacity: true)
      nextPendingEventIndex = 0
      processNextToken()
    }
    let event = pendingEvents[nextPendingEventIndex]
    nextPendingEventIndex += 1
    return event
  }

  /// Returns the parse errors found since the last call, in the order they were found, and
  /// forgets them: the tokenizer's, and tree construction's own.
  public mutating func takeParseErrors() -> [HTMLParseError] {
    let errors = parseErrors + tokenizer.takeParseErrors()
    parseErrors.removeAll()
    return errors
  }
}

// Reading tokens and handing them to the insertion modes.
extension HTMLTreeBuilder {
  private mutating func processNextToken() {
    let isInForeignContent = adjustedCurrentNode.map { $0.namespace != .html } ?? false
    tokenizer.isCDATASectionAllowed = isInForeignContent
    guard let token = tokenizer.nextToken() else {
      stopParsing()
      return
    }
    processTokenizerToken(token)
  }

  /// Hands one of the tokenizer's tokens to tree construction.
  mutating func processTokenizerToken(_ token: HTMLToken) {
    if shouldIgnoreNextLineFeed {
      shouldIgnoreNextLineFeed = false
      if token == .character("\n") { return }
    }
    switch token {
    case .character(let scalar): process(.character(scalar))
    case .comment(let data): processAfterFlushingText(.comment(data))
    case .doctype(let doctype): processAfterFlushingText(.doctype(doctype))
    case .endOfFile: processAfterFlushingText(.endOfFile)
    case .endTag(let name): processAfterFlushingText(.endTag(name))
    case .processingInstruction(let target, let data):
      processAfterFlushingText(.processingInstruction(target: target, data: data))
    case .startTag(let name, let attributes, let isSelfClosing):
      process(startTagNamed: name, attributes: attributes, isSelfClosing: isSelfClosing)
    }
  }

  private mutating func processAfterFlushingText(_ token: TreeToken) {
    flushPendingText()
    process(token)
  }

  private mutating func process(
    startTagNamed name: String,
    attributes: [HTMLAttribute],
    isSelfClosing: Bool
  ) {
    let location = locator.location(of: tokenizer.startTagOffset)
    let position = HTMLSourcePosition(line: location.line, column: location.column)
    let tag = StartTag(
      name: name,
      attributes: attributes,
      isSelfClosing: isSelfClosing,
      position: position
    )
    isSelfClosingFlagAcknowledged = false
    processAfterFlushingText(.startTag(tag))
    if isSelfClosing && !isSelfClosingFlagAcknowledged {
      reportParseError(
        "non-void-html-element-start-tag-with-trailing-solidus",
        line: position.line,
        column: position.column
      )
    }
  }

  /// The tree construction dispatcher
  /// (https://html.spec.whatwg.org/multipage/parsing.html#tree-construction-dispatcher).
  mutating func process(_ token: TreeToken) {
    if isProcessedByInsertionMode(token) {
      process(token, using: mode)
    } else {
      processInForeignContent(token)
    }
  }

  /// Processes `token` "using the rules for" `mode`, leaving the insertion mode alone.
  mutating func process(_ token: TreeToken, using mode: InsertionMode) {
    switch mode {
    case .afterAfterBody: processAfterAfterBody(token)
    case .afterAfterFrameset: processAfterAfterFrameset(token)
    case .afterBody: processAfterBody(token)
    case .afterFrameset: processAfterFrameset(token)
    case .afterHead: processAfterHead(token)
    case .beforeHTML: processBeforeHTML(token)
    case .beforeHead: processBeforeHead(token)
    case .inBody: processInBody(token)
    case .inCaption: processInCaption(token)
    case .inCell: processInCell(token)
    case .inColumnGroup: processInColumnGroup(token)
    case .inFrameset: processInFrameset(token)
    case .inHead: processInHead(token)
    case .inHeadNoscript: processInHeadNoscript(token)
    case .inRow: processInRow(token)
    case .inTable: processInTable(token)
    case .inTableBody: processInTableBody(token)
    case .inTableText: processInTableText(token)
    case .inTemplate: processInTemplate(token)
    case .initial: processInitial(token)
    case .text: processText(token)
    }
  }

  /// Switches the insertion mode to `mode` and processes `token` again under it.
  mutating func reprocess(_ token: TreeToken, in mode: InsertionMode) {
    self.mode = mode
    process(token, using: mode)
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#stop-parsing
  mutating func stopParsing() {
    flushPendingText()
    while !openElements.isEmpty {
      popCurrentNode()
    }
    emit(.finish)
    isFinished = true
  }
}

// What the insertion modes are written in terms of.
extension HTMLTreeBuilder {
  /// Queues `event` for the consumer. Text that was waiting goes first, so events stay in
  /// tree order.
  mutating func emit(_ event: HTMLTreeEvent) {
    flushPendingText()
    pendingEvents.append(event)
  }

  mutating func makeNodeID() -> HTMLNodeID {
    let id = HTMLNodeID(rawValue: nextNodeIDValue)
    nextNodeIDValue += 1
    return id
  }

  /// Records one of tree construction's parse errors, at the end of the token being
  /// processed. The specification gives these errors no codes, so they all share one.
  mutating func parseError() {
    let offset = min(tokenizer.input.position, tokenizer.input.scalars.count)
    let location = locator.location(of: offset)
    reportParseError(.treeConstruction, line: location.line, column: location.column)
  }

  private mutating func reportParseError(_ code: HTMLParseErrorCode, line: Int, column: Int) {
    // The tokenizer found its errors for this token before tree construction saw the token.
    parseErrors.append(contentsOf: tokenizer.takeParseErrors())
    parseErrors.append(HTMLParseError(code: code, line: line, column: column))
  }

  /// Acknowledges the self-closing flag of the start tag being processed: `<br/>` is fine,
  /// `<div/>` is a parse error.
  mutating func acknowledgeSelfClosingFlag() {
    isSelfClosingFlagAcknowledged = true
  }
}

extension HTMLParseErrorCode {
  /// A parse error found by tree construction. The specification names the tokenizer's
  /// errors but says only "parse error" for these, so they share this one code.
  public static let treeConstruction = HTMLParseErrorCode(rawValue: "tree-construction-error")
}
