import DOM

/// A ``DOMTree`` together with the state the HTML standard keeps on nodes that the DOM
/// package does not model yet: each `template` element's template contents and each form
/// control's form owner.
///
/// Parse into it with ``parseDocument(_:isScriptingEnabled:)`` and
/// ``parseFragment(_:into:isScriptingEnabled:)``, then read the nodes through ``dom``.
///
/// Like `DOMTree`, this is a value. Keep it in one stored property and mutate it there, and
/// read `dom` in place (`documentTree.dom.kind(of: node)`) rather than copying it out.
public struct DocumentTree: Sendable {
  /// The nodes. Mutating them directly is allowed; the side tables are not told.
  public var dom: DOMTree

  /// The template contents (a document fragment) of each `template` element the parser
  /// created (https://html.spec.whatwg.org/multipage/scripting.html#template-contents).
  var templateContentsByTemplate: [NodeID: NodeID] = [:]

  /// The form owner of each form-associated element the parser associated with a form
  /// (https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#form-owner).
  var formOwnerByElement: [NodeID: NodeID] = [:]

  public init(dom: DOMTree = DOMTree()) {
    self.dom = dom
  }

  /// The template contents of `template`, or nil when it is not a `template` element made by
  /// the parser.
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#template-contents
  public func templateContents(of template: NodeID) -> NodeID? {
    templateContentsByTemplate[template]
  }

  /// The form that `element` was associated with while parsing, or nil.
  ///
  /// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#form-owner
  public func formOwner(of element: NodeID) -> NodeID? {
    formOwnerByElement[element]
  }
}
