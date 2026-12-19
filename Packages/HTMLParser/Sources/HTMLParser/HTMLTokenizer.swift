import Infra

/// The WHATWG HTML tokenizer
/// (https://html.spec.whatwg.org/multipage/parsing.html#tokenization).
///
/// It turns already-decoded text into ``HTMLToken`` values, one per call to ``nextToken()``:
///
///     var tokenizer = HTMLTokenizer("<p>Hello")
///     while let token = tokenizer.nextToken() {
///       // .startTag(name: "p", ...), .character("H"), ..., .endOfFile
///     }
///
/// Tree construction steers the tokenizer between tokens: it calls ``switchState(to:)`` after
/// start tags such as `<script>`, and keeps ``isCDATASectionAllowed`` up to date. Because the
/// tokenizer never reads ahead of the token it returns, a change made after one token takes
/// effect for the next.
public struct HTMLTokenizer: Sendable {
  /// The tag name of the last start tag this tokenizer produced. An end tag in RCDATA,
  /// RAWTEXT, or script data only counts when its name matches this one. Set it when starting
  /// in one of those states, as fragment parsing does.
  public var lastStartTagName: String?

  /// Whether `<![CDATA[` starts a CDATA section. Tree construction sets this to `true` while
  /// the adjusted current node is an element outside the HTML namespace; otherwise
  /// `<![CDATA[` is a parse error and starts a bogus comment.
  public var isCDATASectionAllowed = false

  var input: InputStream
  var state = State.text(.data)
  var parseErrors: [HTMLParseError] = []
  var tag = TagBuilder()

  /// The offset in the input of the `<` of the start tag being built, or last built. Tree
  /// construction reads it to say where an element came from.
  var startTagOffset = 0
  var comment = ""
  var doctype = HTMLDoctype()
  var processingInstructionTarget = ""
  var processingInstructionData = ""
  var temporaryBuffer: [Unicode.Scalar] = []
  var returnState = State.text(.data)
  var characterReferenceCode: UInt32 = 0

  // One step of the state machine can emit several tokens; they wait here to be handed out.
  private var pendingTokens: [HTMLToken] = []
  private var nextPendingTokenIndex = 0
  private var hasEmittedEndOfFile = false

  // Errors about the input stream itself are reported the first time a code point is
  // consumed, not again when it is reconsumed.
  private var validatedPosition = 0

  /// Creates a tokenizer for `text`, which is the whole document, already decoded.
  public init(_ text: String) {
    input = InputStream(text)
  }

  /// Creates a tokenizer for `units`, UTF-16 code units such as a script's string, which may
  /// hold lone surrogates. Each lone surrogate is a `surrogate-in-input-stream` parse error and
  /// is tokenized as U+FFFD, since a `Unicode.Scalar` cannot be a surrogate.
  public init(utf16 units: some Collection<UInt16>) {
    input = InputStream(utf16: units)
  }

  /// Switches the state machine to `state`, as tree construction does after certain start
  /// tags and as fragment parsing does before the first token.
  public mutating func switchState(to state: HTMLTokenizerState) {
    switch state {
    case .cdataSection: self.state = .text(.cdataSection)
    case .data: self.state = .text(.data)
    case .plaintext: self.state = .text(.plaintext)
    case .rawtext: self.state = .text(.rawtext)
    case .rcdata: self.state = .text(.rcdata)
    case .scriptData: self.state = .text(.scriptData)
    }
  }

  /// Returns the next token, or `nil` once ``HTMLToken/endOfFile`` has been returned.
  public mutating func nextToken() -> HTMLToken? {
    while nextPendingTokenIndex == pendingTokens.count {
      if hasEmittedEndOfFile { return nil }
      pendingTokens.removeAll(keepingCapacity: true)
      nextPendingTokenIndex = 0
      step()
    }
    let token = pendingTokens[nextPendingTokenIndex]
    nextPendingTokenIndex += 1
    return token
  }

  /// Returns the parse errors found since the last call, in the order they were found, and
  /// forgets them.
  public mutating func takeParseErrors() -> [HTMLParseError] {
    let errors = parseErrors
    parseErrors.removeAll()
    return errors
  }
}

// What the state handlers are written in terms of.
extension HTMLTokenizer {
  /// Consumes the next input character. `nil` is the end of the input.
  mutating func consume() -> Unicode.Scalar? {
    let scalar = input.consume()
    if input.position > validatedPosition {
      validatedPosition = input.position
      if let scalar, scalar.value >= 0x7F || scalar.value < 0x20 {
        validateInputStream(scalar, at: input.currentOffset)
      }
    }
    return scalar
  }

  /// Switches to `state`, which will consume the current input character again.
  mutating func reconsume(in state: State) {
    input.reconsume()
    self.state = state
  }

  mutating func emit(_ token: HTMLToken) {
    pendingTokens.append(token)
  }

  mutating func emitCharacter(_ scalar: Unicode.Scalar) {
    pendingTokens.append(.character(scalar))
  }

  mutating func emitEndOfFile() {
    pendingTokens.append(.endOfFile)
    hasEmittedEndOfFile = true
  }

  /// Reports a parse error at the current input character.
  mutating func report(_ code: HTMLParseErrorCode) {
    report(code, at: input.currentOffset)
  }

  /// Reports a parse error at the next input character, for the states that find an error
  /// without consuming anything.
  mutating func reportAtNextInputCharacter(_ code: HTMLParseErrorCode) {
    // The input stream is checked before it is tokenized, so what is wrong with the next
    // input character itself is reported first.
    if input.position >= validatedPosition, let next = input.peek() {
      validatedPosition = input.position + 1
      validateInputStream(next, at: input.position)
    }
    report(code, at: input.position)
  }

  private mutating func report(_ code: HTMLParseErrorCode, at offset: Int) {
    let location = input.location(of: offset)
    parseErrors.append(HTMLParseError(code: code, line: location.line, column: location.column))
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#preprocessing-the-input-stream
  // A surrogate is only in UTF-16 input, where it was replaced by U+FFFD and its offset kept.
  private mutating func validateInputStream(_ scalar: Unicode.Scalar, at offset: Int) {
    if scalar == .replacementCharacter, input.surrogateOffsets.contains(offset) {
      report("surrogate-in-input-stream", at: offset)
    } else if scalar.isNoncharacter {
      report("noncharacter-in-input-stream", at: offset)
    } else if scalar.isControl && !scalar.isHTMLWhitespace && scalar != "\0" {
      report("control-character-in-input-stream", at: offset)
    }
  }
}
