import TextEncoding

/// Turns an XML document into tree-construction events, as HTMLParser's `HTMLTreeBuilder` does
/// for HTML: a consumer pulls one ``XMLTreeEvent`` at a time and applies it to its own tree.
///
/// The first well-formedness error is thrown, after the text read before it, and the builder
/// hands out nothing after it.
public struct XMLTreeBuilder: Sendable {
  private var reader: XMLReader
  private var pendingEvents: [XMLTreeEvent] = []
  private var openElements: [OpenElement] = []
  private var lastNodeID = XMLNodeID.document
  /// Text read but not handed out yet, since more may follow for the same parent.
  private var pendingText = ""
  /// An error found while text was pending, thrown once the text is handed out.
  private var pendingError: XMLSyntaxError?
  private var isFinished = false

  private struct OpenElement {
    var id: XMLNodeID
    var isScript: Bool
  }

  /// Reads a document's text. A document whose public identifier is one of the XHTML or MathML
  /// ones gets `namedCharacterReferences`, as the HTML Standard says.
  public init(
    _ text: String,
    limits: XMLLimits = XMLLimits(),
    namedCharacterReferences: (any XMLNamedCharacterReferences)? = nil
  ) {
    reader = XMLReader(text, limits: limits, namedCharacterReferences: namedCharacterReferences)
  }

  /// Reads a document's bytes, in the encoding its byte order mark names, or else
  /// `transportEncoding`, or else what its XML declaration names, or else UTF-8.
  public init(
    bytes: some Collection<UInt8>,
    transportEncoding: Encoding? = nil,
    limits: XMLLimits = XMLLimits(),
    namedCharacterReferences: (any XMLNamedCharacterReferences)? = nil
  ) {
    reader = XMLReader(
      bytes: bytes, transportEncoding: transportEncoding, limits: limits,
      namedCharacterReferences: namedCharacterReferences)
  }

  /// The encoding the document's bytes were decoded with.
  public var encoding: Encoding { reader.encoding }

  /// The next event, ``XMLTreeEvent/finish`` at the end, and `nil` after that or after an
  /// error.
  public mutating func nextEvent() throws(XMLSyntaxError) -> XMLTreeEvent? {
    while pendingEvents.isEmpty {
      if let pendingError {
        self.pendingError = nil
        throw pendingError
      }
      guard !isFinished else { return nil }
      try readToken()
    }
    return pendingEvents.removeFirst()
  }

  private mutating func readToken() throws(XMLSyntaxError) {
    let token: XMLToken?
    do throws(XMLSyntaxError) {
      token = try reader.nextToken()
    } catch {
      isFinished = true
      guard pendingText.isEmpty else {
        flushText()
        pendingError = error
        return
      }
      throw error
    }
    guard let token else {
      isFinished = true
      return
    }
    if case .text(let text) = token {
      if !openElements.isEmpty { pendingText += text }
      return
    }
    flushText()
    handle(token)
  }

  private mutating func handle(_ token: XMLToken) {
    let parent = openElements.last?.id ?? .document
    switch token {
    case .cdataSection(let text): pendingEvents.append(.insertCDATASection(text, into: parent))
    case .comment(let text): pendingEvents.append(.insertComment(text, into: parent))
    case .declaration, .text: break
    case .documentType(let documentType): insert(documentType)
    case .endOfFile:
      isFinished = true
      pendingEvents.append(.finish)
    case .endTag: closeElement()
    case .processingInstruction(let target, let data):
      pendingEvents.append(.insertProcessingInstruction(target: target, data: data, into: parent))
    case .startTag(let tag): open(tag, into: parent)
    }
  }

  private mutating func open(_ tag: XMLStartTag, into parent: XMLNodeID) {
    lastNodeID = XMLNodeID(rawValue: lastNodeID.rawValue + 1)
    let description = Self.description(of: tag, at: reader.position)
    pendingEvents.append(.createElement(lastNodeID, description))
    pendingEvents.append(.insert(lastNodeID, into: parent))
    openElements.append(OpenElement(id: lastNodeID, isScript: Self.isScript(description)))
    if tag.isEmpty { closeElement() }
  }

  private mutating func closeElement() {
    guard let element = openElements.popLast() else { return }
    pendingEvents.append(.closeElement(element.id))
    if element.isScript { pendingEvents.append(.runScript(element.id)) }
  }

  private mutating func insert(_ documentType: XMLDocumentType) {
    pendingEvents.append(
      .insertDocumentType(
        name: documentType.name,
        publicIdentifier: documentType.publicIdentifier ?? "",
        systemIdentifier: documentType.systemIdentifier ?? ""))
  }

  private mutating func flushText() {
    guard !pendingText.isEmpty, let parent = openElements.last?.id else { return }
    pendingEvents.append(.insertText(pendingText, into: parent))
    pendingText = ""
  }

  private static func description(
    of tag: XMLStartTag,
    at position: XMLSourcePosition
  ) -> XMLElementDescription {
    let name = XMLQualifiedName(tag.name) ?? XMLQualifiedName(prefix: nil, localName: tag.name)
    let attributes = tag.attributes.map { attribute in
      let attributeName =
        XMLQualifiedName(attribute.name) ?? XMLQualifiedName(prefix: nil, localName: attribute.name)
      return XMLTreeAttribute(
        namespace: attribute.namespace, prefix: attributeName.prefix,
        localName: attributeName.localName, value: attribute.value)
    }
    return XMLElementDescription(
      namespace: tag.namespace, prefix: name.prefix, localName: name.localName,
      attributes: attributes, position: position)
  }

  /// Whether the HTML Standard runs the element as a script at its end tag: an HTML or SVG
  /// `script`.
  private static func isScript(_ element: XMLElementDescription) -> Bool {
    let scriptNamespaces = ["http://www.w3.org/1999/xhtml", "http://www.w3.org/2000/svg"]
    guard let namespace = element.namespace else { return false }
    return element.localName == "script" && scriptNamespaces.contains(namespace)
  }
}
