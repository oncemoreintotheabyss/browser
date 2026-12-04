/// The context element of the HTML fragment parsing algorithm
/// (https://html.spec.whatwg.org/multipage/parsing.html#html-fragment-parsing-algorithm): the
/// element whose `innerHTML` is being set, described as plain data.
public struct HTMLFragmentContext: Equatable, Sendable {
  public var namespace: HTMLNamespace
  public var localName: String

  /// The context element's attributes. The parser only reads `encoding` on a MathML
  /// `annotation-xml`, which decides whether HTML is allowed directly inside it.
  public var attributes: [HTMLTreeAttribute]

  /// Whether the context element is a `form` or has a `form` ancestor. A `<form>` start tag
  /// in the fragment is then ignored, as it is inside a form in a document.
  public var hasFormAncestor: Bool

  /// The mode of the context element's document. A `<table>` does not close a `<p>` in
  /// quirks mode.
  public var documentMode: HTMLDocumentMode

  public init(
    namespace: HTMLNamespace = .html,
    localName: String,
    attributes: [HTMLTreeAttribute] = [],
    hasFormAncestor: Bool = false,
    documentMode: HTMLDocumentMode = .noQuirks
  ) {
    self.namespace = namespace
    self.localName = localName
    self.attributes = attributes
    self.hasFormAncestor = hasFormAncestor
    self.documentMode = documentMode
  }
}
