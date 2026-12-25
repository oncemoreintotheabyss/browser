import CSSParser
import Infra

/// `text-decoration` and `text-decoration-line`, already valid, as CSSOM writes their specified
/// values: the line's keywords in the grammar's order, and the shorthand's longhands each from
/// its part, a part left out at its initial value.
enum TextDecorationSpecifiedSerialization {
  /// The line keywords in the order CSS Text Decoration 3 lists them, as browsers write them.
  private static let lineKeywords = ["underline", "overline", "line-through", "blink"]

  private static let styleKeywords: Set<String> = ["dashed", "dotted", "double", "solid", "wavy"]

  /// `text-decoration-line`: `none`, or its keywords in the grammar's order.
  static func line(_ components: [CSSComponentValue]) -> String? {
    let keywords = components.compactMap(keyword)
    guard keywords.count == components.count else { return nil }
    if keywords == ["none"] { return "none" }
    return lineKeywords.filter(keywords.contains).joined(separator: " ")
  }

  /// The longhands of `text-decoration`, in `DeclarationParser`'s order: line, thickness,
  /// style, and color.
  static func longhandValues(_ components: [CSSComponentValue]) -> [String]? {
    var line: [CSSComponentValue] = []
    var thickness = "auto"
    var style = "solid"
    var color = "currentcolor"
    for component in components {
      let word = keyword(component)
      if let word, word == "none" || lineKeywords.contains(word) {
        line.append(component)
      } else if let word, styleKeywords.contains(word) {
        style = word
      } else if let word, word == "auto" || word == "from-font" {
        thickness = word
      } else if SpecifiedComponent.isLength(component) {
        guard let length = SpecifiedComponent.length(component) else { return nil }
        thickness = length
      } else {
        guard let written = SpecifiedComponent.color(component) else { return nil }
        color = written
      }
    }
    let lineValue = line.isEmpty ? "none" : self.line(line)
    return lineValue.map { [$0, thickness, style, color] }
  }

  /// The shorthand from its longhands' values: those that are not initial, line, style,
  /// thickness, and color, or `none` when all are.
  static func shorthandValue(line: String, thickness: String, style: String, color: String)
    -> String
  {
    let parts = [
      line == "none" ? nil : line, style == "solid" ? nil : style,
      thickness == "auto" ? nil : thickness, color == "currentcolor" ? nil : color,
    ].compactMap(\.self)
    return parts.isEmpty ? "none" : parts.joined(separator: " ")
  }

  private static func keyword(_ component: CSSComponentValue) -> String? {
    guard case .identifier(let word) = component.tokenKind else { return nil }
    return word.asciiLowercased()
  }
}
