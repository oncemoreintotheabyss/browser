import CSSParser
import Infra

/// `vertical-align`, already valid, as browsers write the CSS Inline 3 shorthand's specified
/// value: the baseline source, the alignment, then the shift, each left out at its initial
/// value (`auto`, `baseline`, and a zero), and `baseline` when all three are.
enum VerticalAlignSpecifiedSerialization {
  /// The value, or nil when a part has no serialization here.
  static func value(of components: [CSSComponentValue]) -> String? {
    var source: String?
    var alignment: String?
    var shift: String?
    for component in components {
      if case .identifier(let name) = component.tokenKind {
        let keyword = name.asciiLowercased()
        if keyword == "first" || keyword == "last" {
          source = keyword
        } else if VerticalAlignGrammar.alignmentKeywords.contains(keyword) {
          alignment = keyword == "baseline" ? nil : keyword
        } else {
          shift = keyword
        }
      } else {
        guard let length = SpecifiedComponent.length(component) else { return nil }
        shift = isZero(component) ? nil : length
      }
    }
    let parts = [source, alignment, shift].compactMap(\.self)
    return parts.isEmpty ? "baseline" : parts.joined(separator: " ")
  }

  private static func isZero(_ component: CSSComponentValue) -> Bool {
    switch component.tokenKind {
    case .number(let value), .percentage(let value), .dimension(let value, _): value.value == 0
    default: false
    }
  }
}
