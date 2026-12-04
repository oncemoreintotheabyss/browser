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
    case .button: Self.isRegularBoundary(element) || element.isHTML("button")
    case .listItem: Self.isRegularBoundary(element) || element.isHTML(oneOf: ["ol", "ul"])
    case .regular: Self.isRegularBoundary(element)
    case .table: element.isHTML(oneOf: ["html", "table", "template"])
    }
  }

  private static let htmlBoundaries: Set<String> = [
    "applet", "caption", "html", "marquee", "object", "select", "table", "td", "template", "th",
  ]

  private static func isRegularBoundary(_ element: OpenElement) -> Bool {
    switch element.namespace {
    case .html: htmlBoundaries.contains(element.localName)
    case .mathML: ElementNames.mathMLSpecial.contains(element.localName)
    case .svg: ElementNames.svgSpecial.contains(element.localName)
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
