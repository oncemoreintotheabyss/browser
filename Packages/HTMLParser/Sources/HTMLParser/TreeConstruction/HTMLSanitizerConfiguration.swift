/// What tree construction does with an element its sanitizer configuration looks at: the
/// specification's "sanitizer action"
/// (https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#sanitizer-action).
public enum HTMLSanitizerAction: Equatable, Sendable {
  /// Insert the element as usual.
  case keep

  /// Leave the element and everything parsed inside it out of the tree.
  case remove

  /// Leave the element out of the tree and insert what is parsed inside it where the element
  /// would have gone.
  case replaceWithChildren
}

/// The parser's "parser sanitizer configuration"
/// (https://html.spec.whatwg.org/multipage/parsing.html#parser-sanitizer-configuration): the
/// questions tree construction asks as it builds the tree, so that what the configuration does
/// not allow never reaches it.
///
/// The configuration itself (a `SanitizerConfig`) belongs to another package; whoever starts
/// the parser makes it conform.
public protocol HTMLSanitizerConfiguration: Sendable {
  /// "Get the sanitizer action for an element name".
  ///
  /// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#get-the-sanitizer-action-for-an-element-name
  func action(forElementNamed localName: String, namespace: HTMLNamespace) -> HTMLSanitizerAction

  /// Whether the configuration "allows an attribute" with this name, namespace, and value on an
  /// element with this name and namespace.
  ///
  /// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#sanitizer-config-allows-an-attribute
  func allowsAttribute(
    _ attribute: HTMLTreeAttribute,
    onElementNamed localName: String,
    namespace: HTMLNamespace
  ) -> Bool

  /// Whether the configuration "allows comments".
  var allowsComments: Bool { get }

  /// Whether the configuration "allows processing instruction target" `target`.
  func allowsProcessingInstruction(target: String) -> Bool
}
