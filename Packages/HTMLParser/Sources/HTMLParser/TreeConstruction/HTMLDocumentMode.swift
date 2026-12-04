/// The rendering mode of a document, which the parser decides from the DOCTYPE
/// (https://dom.spec.whatwg.org/#concept-document-mode).
public enum HTMLDocumentMode: Equatable, Sendable {
  case limitedQuirks
  case noQuirks
  case quirks
}
