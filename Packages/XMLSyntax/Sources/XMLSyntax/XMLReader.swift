/// Reads an XML document into tokens and checks that the document is well-formed: on top of
/// each token's own grammar, which ``XMLTokenizer`` checks, that there is one root element,
/// that elements nest and their end tags match, and that nothing but comments, processing
/// instructions, and white space surrounds the root element.
///
/// The first error is thrown, and the reader hands out nothing after it.
public struct XMLReader: Sendable {
  private var tokenizer: XMLTokenizer
  private var openElements: [String] = []
  private var hasRootElement = false
  private var hasFailed = false

  public init(_ text: String, limits: XMLLimits = XMLLimits()) {
    tokenizer = XMLTokenizer(text, limits: limits)
  }

  /// Where the token last handed out began.
  public var position: XMLSourcePosition { tokenizer.tokenStart }

  /// The next token, ``XMLToken/endOfFile`` at the end, and `nil` after that.
  public mutating func nextToken() throws(XMLSyntaxError) -> XMLToken? {
    guard !hasFailed else { return nil }
    tokenizer.isInsideRootElement = !openElements.isEmpty
    do throws(XMLSyntaxError) {
      guard let token = try tokenizer.nextToken() else { return nil }
      try check(token)
      return token
    } catch {
      hasFailed = true
      throw error
    }
  }

  /// Reads the whole document, and throws its first error if it is not well-formed.
  public mutating func readToEnd() throws(XMLSyntaxError) {
    while try nextToken() != nil {}
  }

  private mutating func check(_ token: XMLToken) throws(XMLSyntaxError) {
    switch token {
    case .startTag(let tag): try open(tag)
    case .endTag(let name): try close(name)
    case .text(let text): try checkOutsideRootElement(text)
    case .cdataSection: try checkInsideRootElement()
    case .endOfFile: try checkEnd()
    case .comment, .declaration, .processingInstruction: break
    }
  }

  private mutating func open(_ tag: XMLStartTag) throws(XMLSyntaxError) {
    if openElements.isEmpty, hasRootElement { throw error(.contentOutsideRootElement) }
    hasRootElement = true
    if openElements.count >= tokenizer.limits.nestingDepth { throw error(.nestingTooDeep) }
    if !tag.isEmpty { openElements.append(tag.name) }
  }

  private mutating func close(_ name: String) throws(XMLSyntaxError) {
    guard openElements.last == name else { throw error(.mismatchedEndTag) }
    openElements.removeLast()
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
