// Sanitizing while parsing: the steps that ask the parser sanitizer configuration
// (https://html.spec.whatwg.org/multipage/parsing.html#parser-sanitizer-configuration), and
// the insertion target redirection map that replacing an element with its children fills.
extension HTMLTreeBuilder {
  /// The sanitizer action for `element`: keep it when the parser does not sanitize.
  func sanitizerAction(for element: OpenElement) -> HTMLSanitizerAction {
    sanitizer?.action(forElementNamed: element.localName, namespace: element.namespace) ?? .keep
  }

  /// The attributes of `attributes` that the configuration allows on an element with this name
  /// and namespace: all of them when the parser does not sanitize.
  func sanitized(
    _ attributes: [HTMLTreeAttribute],
    onElementNamed localName: String,
    namespace: HTMLNamespace
  ) -> [HTMLTreeAttribute] {
    guard let sanitizer else { return attributes }
    return attributes.filter {
      sanitizer.allowsAttribute($0, onElementNamed: localName, namespace: namespace)
    }
  }

  /// Whether a comment token's comment goes in the tree.
  var isCommentAllowed: Bool {
    sanitizer?.allowsComments ?? true
  }

  /// Whether a processing instruction token's node goes in the tree.
  func isProcessingInstructionAllowed(target: String) -> Bool {
    sanitizer?.allowsProcessingInstruction(target: target) ?? true
  }

  /// The adjusted insertion location
  /// (https://html.spec.whatwg.org/multipage/parsing.html#adjusted-insertion-location): where
  /// what goes at `point` goes, after following the insertion target redirection map.
  ///
  /// The map's locations are themselves adjusted when they are recorded, so one lookup is
  /// enough.
  func adjusted(_ point: HTMLInsertionPoint) -> HTMLInsertionPoint {
    redirections[point.parent] ?? point
  }
}
