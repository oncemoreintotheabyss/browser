import CSSParser
import Infra

/// `vertical-align`, already valid, as browsers write the CSS Inline 3 shorthand's specified
/// value: the baseline source, the alignment, then the shift, each left out at its initial
/// value (`auto`, `baseline`, and a zero), and `baseline` when all three are.
enum VerticalAlignSpecifiedSerialization {
  /// The values of `baseline-source`, `alignment-baseline`, and `baseline-shift`, in that
  /// order, with a part left out at its initial value; nil when a part has no serialization
  /// here.
  static func longhandValues(of components: [CSSComponentValue]) -> [String]? {
    var source = "auto"
    var alignment = "baseline"
    var shift = "0px"
    for component in components {
      if case .identifier(let name) = component.tokenKind {
        let keyword = name.asciiLowercased()
        if keyword == "first" || keyword == "last" {
          source = keyword
        } else if VerticalAlignGrammar.alignmentKeywords.contains(keyword) {
          alignment = keyword
        } else {
          shift = keyword
        }
      } else {
        guard let length = SpecifiedComponent.length(component) else { return nil }
        shift = isZero(component) ? "0px" : length
      }
    }
    return [source, alignment, shift]
  }

  /// The shorthand from its longhands' values, in the order `longhandValues(of:)` gives them.
  static func shorthandValue(_ values: [String]) -> String {
    let initial = ["auto", "baseline", "0px"]
    let parts = zip(values, initial).compactMap { value, initial in
      value == initial ? nil : value
    }
    return parts.isEmpty ? "baseline" : parts.joined(separator: " ")
  }

  private static func isZero(_ component: CSSComponentValue) -> Bool {
    switch component.tokenKind {
    case .number(let value), .dimension(let value, _): value.value == 0
    default: false
    }
  }
}
