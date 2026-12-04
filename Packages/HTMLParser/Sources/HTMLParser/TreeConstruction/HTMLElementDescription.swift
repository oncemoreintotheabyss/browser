/// What the consumer needs to create an element: the payload of
/// ``HTMLTreeEvent/createElement(_:_:)``.
public struct HTMLElementDescription: Equatable, Sendable {
  public var namespace: HTMLNamespace

  /// The local name, with the case SVG wants in foreign content (`foreignObject`).
  public var localName: String

  /// The attributes in source order, with unique names.
  public var attributes: [HTMLTreeAttribute]

  /// Where the element's start tag begins, at its `<`. It is `nil` for an element that has no
  /// start tag of its own at that place: an implied `html`, `head`, `body`, `tbody`, and so
  /// on, and a formatting element the parser reopens.
  public var position: HTMLSourcePosition?

  /// The form element pointer when the element was created, if the parser's side of the
  /// conditions for associating a form control with it holds: a `form` is open, the parser is
  /// not inside a `template`, and this is not fragment parsing. The consumer checks its own
  /// side before associating: the element is form-associated, it is not a listed element with
  /// a `form` attribute, and it ends up in the same tree as the form
  /// (https://html.spec.whatwg.org/multipage/parsing.html#create-an-element-for-the-token).
  public var formOwner: HTMLNodeID?

  public init(
    namespace: HTMLNamespace = .html,
    localName: String,
    attributes: [HTMLTreeAttribute] = [],
    position: HTMLSourcePosition? = nil,
    formOwner: HTMLNodeID? = nil
  ) {
    self.namespace = namespace
    self.localName = localName
    self.attributes = attributes
    self.position = position
    self.formOwner = formOwner
  }
}
