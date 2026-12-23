import DOM

/// The native function behind `getComputedStyle()`: the page's ``ComputedStyleReading``.
///
/// https://drafts.csswg.org/cssom/#dom-window-getcomputedstyle
extension DOMBindings {
  func installStyleFunctions() {
    define("computedValue") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .string("") }
      return .string(
        self.host.computedStyle.propertyValue(
          arguments.string(1), of: element, pseudoElement: arguments.optionalString(2),
          in: self.host.tree))
    }
  }
}
