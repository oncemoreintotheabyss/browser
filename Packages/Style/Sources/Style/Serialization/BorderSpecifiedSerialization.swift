import CSSParser
import Infra

/// `border`, its sides, and its flow-relative sides and axes, already valid, as CSSOM writes
/// their specified values: each side's width, style, and color from its part, a part left out
/// at its initial value, and the shorthand back from them.
///
/// `border-image` is not supported, so `border` neither resets it nor checks it.
enum BorderSpecifiedSerialization {
  private static let widthKeywords: Set<String> = ["medium", "thick", "thin"]

  private static let styleKeywords: Set<String> = [
    "dashed", "dotted", "double", "groove", "hidden", "inset", "none", "outset", "ridge", "solid",
  ]

  /// The sides a shorthand of lines sets, each as the prefix of its three longhands.
  private static func sides(of name: String) -> [String]? {
    switch name {
    case "border": ["top", "right", "bottom", "left"].map { "border-\($0)" }
    case "border-block", "border-inline": ["start", "end"].map { "\(name)-\($0)" }
    case "border-block-end", "border-block-start", "border-bottom", "border-inline-end",
      "border-inline-start", "border-left", "border-right", "border-top":
      [name]
    default: nil
    }
  }

  /// The longhands of a shorthand of lines, in `DeclarationParser`'s order: each side's width,
  /// style, and color.
  static func longhandNames(of name: String) -> [String]? {
    sides(of: name)?.flatMap { ["\($0)-width", "\($0)-style", "\($0)-color"] }
  }

  /// Each longhand's value, the same line repeated on every side; nil for another property or
  /// a part this cannot write.
  static func longhandValues(of name: String, _ components: [CSSComponentValue]) -> [String]? {
    guard let sides = sides(of: name), let line = line(components) else { return nil }
    return Array(Array(repeating: line, count: sides.count).joined())
  }

  /// The shorthand from its longhands' values, in `longhandNames(of:)`'s order: the line when
  /// every side has the same one, written width, style, color without the initial values, or
  /// `none` when all are; empty when the sides differ.
  static func shorthandValue(_ values: [String]) -> String {
    let line = Array(values.prefix(3))
    for start in stride(from: 3, to: values.count, by: 3)
    where Array(values[start..<start + 3]) != line {
      return ""
    }
    let initial = ["medium", "none", "currentcolor"]
    let parts = zip(line, initial).compactMap { value, initial in value == initial ? nil : value }
    return parts.isEmpty ? "none" : parts.joined(separator: " ")
  }

  /// `<line-width> || <line-style> || <color>` as width, style, and color.
  private static func line(_ components: [CSSComponentValue]) -> [String]? {
    var width = "medium"
    var style = "none"
    var color = "currentcolor"
    for component in components {
      let word = keyword(component)
      if let word, widthKeywords.contains(word) {
        width = word
      } else if let word, styleKeywords.contains(word) {
        style = word
      } else if SpecifiedComponent.isLength(component) {
        guard let length = SpecifiedComponent.length(component) else { return nil }
        width = length
      } else {
        guard let written = SpecifiedComponent.color(component) else { return nil }
        color = written
      }
    }
    return [width, style, color]
  }

  private static func keyword(_ component: CSSComponentValue) -> String? {
    guard case .identifier(let word) = component.tokenKind else { return nil }
    return word.asciiLowercased()
  }
}
