/// One piece of an XML document, as ``XMLTokenizer`` reads it.
public enum XMLToken: Equatable, Sendable {
  /// A CDATA section's text.
  case cdataSection(String)
  /// A comment's text.
  case comment(String)
  /// The XML declaration, which only comes first.
  case declaration(XMLDeclaration)
  /// The document type declaration. Its internal subset has been read.
  case documentType(XMLDocumentType)
  /// The end of the text. It is the last token.
  case endOfFile
  /// An end tag.
  case endTag(name: String)
  /// A processing instruction. `data` is empty when there is none.
  case processingInstruction(target: String, data: String)
  /// A start tag, or an empty-element tag.
  case startTag(XMLStartTag)
  /// Character data, with references replaced and line ends normalized.
  case text(String)
}
