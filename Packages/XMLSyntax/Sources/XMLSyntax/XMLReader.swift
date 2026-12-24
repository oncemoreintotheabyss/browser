import TextEncoding

/// Reads an XML document into tokens and checks that the document is well-formed: on top of
/// each token's own grammar, which ``XMLTokenizer`` checks, that there is one root element,
/// that elements nest and their end tags match, and that nothing but comments, processing
/// instructions, and white space surrounds the root element. It processes namespaces as
/// Namespaces in XML 1.0 says, resolving each element's and attribute's namespace.
///
/// The first error is thrown, and the reader hands out nothing after it.
public struct XMLReader: Sendable {
  private var tokenizer: XMLTokenizer
  private var openElements: [String] = []
  private var namespaces = XMLNamespaceScopes()
  private var hasRootElement = false
  private var hasFailed = false
  private var hasDocumentType = false

  /// An error found before the first token, while decoding the document's bytes.
  private var decodingError: XMLSyntaxError?

  /// Reads a document's text. A document whose public identifier is one of the XHTML or MathML
  /// ones gets `namedCharacterReferences`, as the HTML Standard says.
  public init(
    _ text: String,
    limits: XMLLimits = XMLLimits(),
    namedCharacterReferences: (any XMLNamedCharacterReferences)? = nil
  ) {
    tokenizer = XMLTokenizer(
      text, limits: limits, namedCharacterReferences: namedCharacterReferences)
  }

  /// Reads a document's bytes, in the encoding its byte order mark names, or else
  /// `transportEncoding` (a response's `charset`), or else what its XML declaration names, or
  /// else UTF-8. An error in decoding them is the first thing ``nextToken()`` throws.
  public init(
    bytes: some Collection<UInt8>,
    transportEncoding: Encoding? = nil,
    limits: XMLLimits = XMLLimits(),
    namedCharacterReferences: (any XMLNamedCharacterReferences)? = nil
  ) {
    let decoder = XMLDocumentDecoder(bytes: Array(bytes), transportEncoding: transportEncoding)
    let encoding = Result { () throws(XMLSyntaxError) in try decoder.encoding() }
    let decoded = encoding.flatMap { encoding in
      Result { () throws(XMLSyntaxError) in try decoder.text(in: encoding) }
    }
    self.init(
      (try? decoded.get()) ?? "", limits: limits,
      namedCharacterReferences: namedCharacterReferences)
    self.encoding = (try? encoding.get()) ?? .utf8
    if case .failure(let error) = decoded { decodingError = error }
  }

  /// The encoding the document's bytes were decoded with: UTF-8 for a document read as text,
  /// or when no encoding could be found.
  public private(set) var encoding = Encoding.utf8

  /// Where the token last handed out began.
  public var position: XMLSourcePosition { tokenizer.tokenStart }

  /// The next token, ``XMLToken/endOfFile`` at the end, and `nil` after that.
  public mutating func nextToken() throws(XMLSyntaxError) -> XMLToken? {
    guard !hasFailed else { return nil }
    if let decodingError {
      hasFailed = true
      throw decodingError
    }
    tokenizer.isInsideRootElement = !openElements.isEmpty
    do throws(XMLSyntaxError) {
      guard let token = try tokenizer.nextToken() else { return nil }
      return try check(token)
    } catch {
      hasFailed = true
      throw error
    }
  }

  /// Reads the whole document, and throws its first error if it is not well-formed.
  public mutating func readToEnd() throws(XMLSyntaxError) {
    while try nextToken() != nil {}
  }

  /// Checks the token, and returns it with its names' namespaces resolved.
  private mutating func check(_ token: XMLToken) throws(XMLSyntaxError) -> XMLToken {
    switch token {
    case .startTag(let tag): return .startTag(try open(tag))
    case .endTag(let name): try close(name)
    case .text(let text): try checkOutsideRootElement(text)
    case .cdataSection: try checkInsideRootElement()
    case .endOfFile: try checkEnd()
    case .processingInstruction(let target, _):
      if target.contains(":") { throw error(.invalidQualifiedName) }
    case .documentType(let documentType):
      if hasRootElement || hasDocumentType { throw error(.misplacedDocumentType) }
      hasDocumentType = true
      if XMLQualifiedName(documentType.name) == nil { throw error(.invalidQualifiedName) }
    case .comment, .declaration: break
    }
    return token
  }

  private mutating func open(_ tag: XMLStartTag) throws(XMLSyntaxError) -> XMLStartTag {
    if openElements.isEmpty, hasRootElement { throw error(.contentOutsideRootElement) }
    hasRootElement = true
    if openElements.count >= tokenizer.limits.nestingDepth { throw error(.nestingTooDeep) }
    let resolved = try namespaces.open(tag, at: tokenizer.tokenStart)
    if tag.isEmpty {
      namespaces.close()
    } else {
      openElements.append(tag.name)
    }
    return resolved
  }

  private mutating func close(_ name: String) throws(XMLSyntaxError) {
    guard openElements.last == name else { throw error(.mismatchedEndTag) }
    openElements.removeLast()
    namespaces.close()
  }

  private func checkOutsideRootElement(_ text: String) throws(XMLSyntaxError) {
    guard openElements.isEmpty else { return }
    if !text.unicodeScalars.allSatisfy(XMLCharacterClasses.isWhitespace) {
      throw error(.contentOutsideRootElement)
    }
  }

  private func checkInsideRootElement() throws(XMLSyntaxError) {
    if openElements.isEmpty { throw error(.contentOutsideRootElement) }
  }

  private func checkEnd() throws(XMLSyntaxError) {
    if !openElements.isEmpty { throw error(.unexpectedEndOfFile) }
    if !hasRootElement { throw error(.missingRootElement) }
  }

  private func error(_ code: XMLSyntaxErrorCode) -> XMLSyntaxError {
    XMLSyntaxError(code: code, position: tokenizer.tokenStart)
  }
}
