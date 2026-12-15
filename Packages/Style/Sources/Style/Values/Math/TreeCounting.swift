import CSSParser

/// `sibling-index()` and `sibling-count()`: the element's position among
/// its parent's element children, from 1, and how many there are. A
/// declaration that uses them is kept unparsed and parsed again when the
/// element is computed, as one with `currentcolor` inside a function is.
/// A pseudo-element counts as its originating element.
///
/// https://drafts.csswg.org/css-values-5/#tree-counting
struct TreeCounting: Sendable, Hashable {
  var index: Int
  var count: Int

  /// The element's, while a declaration is parsed again at computed-value
  /// time; nil while parsing a stylesheet, when they are not known.
  @TaskLocal static var current: TreeCounting?

  /// What a declaration is checked with while parsing a stylesheet.
  static let placeholder = TreeCounting(index: 1, count: 1)

  static let functionNames: Set<String> = ["sibling-count", "sibling-index"]

  /// The value of `sibling-index()` or `sibling-count()`, which take no
  /// arguments; nil while the element is not known.
  static func value(of name: String, arguments: [[CSSComponentValue]]) -> Double? {
    guard arguments.count == 1, arguments[0].allSatisfy(\.isWhitespace), let current else {
      return nil
    }
    return Double(name == "sibling-index" ? current.index : current.count)
  }

  /// Whether `values` call either function, at any depth.
  static func isUsed(in values: [CSSComponentValue]) -> Bool {
    values.contains { value in
      switch value {
      case .block(let block): isUsed(in: block.value)
      case .function(let function):
        functionNames.contains(function.name.lowercased()) || isUsed(in: function.value)
      case .token: false
      }
    }
  }
}
