/// The kinds of scope a search of the stack of open elements can be limited to
/// (https://html.spec.whatwg.org/multipage/parsing.html#has-an-element-in-the-specific-scope).
enum ElementScope: Sendable {
  case button
  case listItem
  case regular
  case table

  /// Whether the search stops at `element`.
  func isBoundary(_ element: OpenElement) -> Bool {
    switch self {
    case .button: element.isScopeBoundary || element.isHTML("button")
    case .listItem: element.isScopeBoundary || element.isHTML(oneOf: ElementNames.listContainers)
    case .regular: element.isScopeBoundary
    case .table: element.isHTML(oneOf: ElementNames.tableScopeBoundaries)
    }
  }
}

extension HTMLTreeBuilder {
  /// Whether the stack of open elements has an element that `matches` in `scope`.
  func hasElementInScope(
    _ scope: ElementScope = .regular,
    where matches: (OpenElement) -> Bool
  ) -> Bool {
    for element in openElements.reversed() {
      if matches(element) { return true }
      if scope.isBoundary(element) { return false }
    }
    return false
  }

  /// Whether the stack of open elements has an HTML element called `name` in `scope`.
  func hasInScope(_ name: String, _ scope: ElementScope = .regular) -> Bool {
    hasElementInScope(scope) { $0.isHTML(name) }
  }

  /// Whether the stack of open elements has an HTML element with one of `names` in `scope`.
  func hasInScope(oneOf names: Set<String>, _ scope: ElementScope = .regular) -> Bool {
    hasElementInScope(scope) { $0.isHTML(oneOf: names) }
  }
}
