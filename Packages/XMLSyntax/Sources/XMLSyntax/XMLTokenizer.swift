/// Reads an XML document's text into tokens, checking each against the grammar of XML 1.0
/// (Fifth Edition) and stopping at the first error.
///
/// What spans tokens (elements nest and match, one root element) is ``XMLReader``'s check.
public struct XMLTokenizer: Sendable {
  var scanner: XMLScanner
  let limits: XMLLimits
  /// Where the token last handed out began.
  public private(set) var tokenStart = XMLSourcePosition.start
  /// Whether the tokenizer is inside the root element, where references may appear in text.
  /// ``XMLReader`` keeps it current.
  public var isInsideRootElement = false
  private var isFinished = false
  /// Whether the XML declaration says the document is standalone.
  var isStandalone = false
  /// What the internal subset declared.
  var definition = XMLDocumentTypeDefinition()
  /// The parameter entities being expanded, outermost first.
  var parameterEntitiesBeingExpanded: [String] = []
  /// How many entity references have been expanded, against `XMLLimits.entityExpansions`.
  var entityExpansions = 0
  /// The internal entities whose replacement text is being read as content, outermost first.
  var entityFrames: [XMLEntityFrame] = []
  /// The general entities being expanded, in content or in an attribute value, outermost
  /// first.
  var generalEntitiesBeingExpanded: [String] = []
  /// Bytes of replacement text expanded so far, against the amplification limit.
  var expandedEntityBytes = 0
  /// Bytes of the document read when the outermost expansion began.
  var inputReadBeforeExpansion = 0

  /// The HTML Standard's named character references, for a document whose public identifier
  /// gets them.
  let namedCharacterReferences: (any XMLNamedCharacterReferences)?

  public init(
    _ text: String,
    limits: XMLLimits = XMLLimits(),
    namedCharacterReferences: (any XMLNamedCharacterReferences)? = nil
  ) {
    scanner = XMLScanner(text)
    self.limits = limits
    self.namedCharacterReferences = namedCharacterReferences
  }

  /// The next token, ``XMLToken/endOfFile`` at the end, and `nil` after that.
  public mutating func nextToken() throws(XMLSyntaxError) -> XMLToken? {
    guard !isFinished else { return nil }
    while true {
      while scanner.isAtEnd, !entityFrames.isEmpty { try leaveEntity() }
      tokenStart = entityFrames.first?.reference ?? scanner.position
      guard let scalar = scanner.peek() else {
        isFinished = true
        return .endOfFile
      }
      if scalar == "<" { return try readMarkup() }
      if let text = try readText() { return text }
    }
  }

  private mutating func readMarkup() throws(XMLSyntaxError) -> XMLToken {
    if entityFrames.isEmpty, tokenStart.offset == 0, isAtDeclaration {
      _ = scanner.skip("<?xml")
      let declaration = try readDeclaration()
      isStandalone = declaration.standalone == true
      return .declaration(declaration)
    }
    if scanner.skip("<?") { return try readProcessingInstruction() }
    if scanner.skip("<!--") { return .comment(try readComment()) }
    if scanner.skip("<![CDATA[") { return .cdataSection(try readCDATASection()) }
    if scanner.skip("<!DOCTYPE") { return .documentType(try readDocumentType()) }
    if scanner.skip("</") {
      let name = try readEndTag()
      try closeElementInEntity()
      return .endTag(name: name)
    }
    scanner.advance()
    guard let scalar = scanner.peek(), XMLCharacterClasses.isNameStart(scalar) else {
      throw error(.invalidMarkup, at: tokenStart)
    }
    let tag = try readStartTag()
    if !tag.isEmpty { openElementInEntity() }
    return .startTag(tag)
  }

  /// Whether the text starts with `<?xml` and white space: the XML declaration, rather than a
  /// processing instruction whose target merely starts with `xml`.
  private var isAtDeclaration: Bool {
    for whitespace in [" ", "\t", "\n", "\r"] where scanner.hasPrefix("<?xml" + whitespace) {
      return true
    }
    return false
  }

  /// Reads one character, which must be a `Char`.
  mutating func readCharacter() throws(XMLSyntaxError) -> Unicode.Scalar {
    let position = scanner.position
    guard let scalar = scanner.advance() else { throw error(.unexpectedEndOfFile) }
    guard XMLCharacterClasses.isCharacter(scalar) else {
      throw error(.invalidCharacter, at: position)
    }
    return scalar
  }

  /// Reads a `Name`.
  mutating func readName() throws(XMLSyntaxError) -> String {
    let start = scanner.position
    guard let first = scanner.peek(), XMLCharacterClasses.isNameStart(first) else {
      throw error(.invalidName)
    }
    var name = ""
    while let scalar = scanner.peek(), XMLCharacterClasses.isName(scalar) {
      name.unicodeScalars.append(scalar)
      scanner.advance()
      if name.utf8.count > limits.nameLength { throw error(.nameTooLong, at: start) }
    }
    return name
  }

  /// Throws when `content` has grown past the content limit.
  func checkLength(of content: String, from start: XMLSourcePosition) throws(XMLSyntaxError) {
    if content.utf8.count > limits.contentLength { throw error(.contentTooLong, at: start) }
  }

  /// An error at `position`, or where the scanner is; inside an entity's replacement text,
  /// at the outermost entity's reference instead.
  func error(_ code: XMLSyntaxErrorCode, at position: XMLSourcePosition? = nil) -> XMLSyntaxError {
    XMLSyntaxError(
      code: code, position: entityFrames.first?.reference ?? position ?? scanner.position)
  }
}
