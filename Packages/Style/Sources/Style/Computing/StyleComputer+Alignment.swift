import StyleOutput

extension StyleComputer {
  /// The box alignment properties: the keywords as specified, but
  /// `flex-start` and `flex-end` as `flow-start` and `flow-end`, whose
  /// legacy aliases they are, and `legacy` alone in `justify-items` as the
  /// parent's legacy value, or `normal` (CSS Box Alignment 3, sections 5
  /// and 6).
  func computeAlignment(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    guard case .keyword(let keyword) = value else { return }
    let text = Self.flowRelative(keyword)
    switch property {
    case .alignContent:
      if let value = ContentDistribution(cssText: text) { style.update(\.alignContent, to: value) }
    case .alignItems:
      if let value = ItemAlignment(cssText: text) { style.update(\.alignItems, to: value) }
    case .alignSelf:
      if let value = ItemAlignment(cssText: text) { style.update(\.alignSelf, to: value) }
    case .justifyContent:
      if let value = ContentDistribution(cssText: text) {
        style.update(\.justifyContent, to: value)
      }
    case .justifyItems where text == "legacy":
      style.update(\.justifyItems, to: initialJustifyItems)
    case .justifyItems:
      if let value = ItemAlignment(cssText: text) { style.update(\.justifyItems, to: value) }
    case .justifySelf:
      if let value = ItemAlignment(cssText: text) { style.update(\.justifySelf, to: value) }
    default:
      break
    }
  }

  /// `justify-items`' initial value, `legacy`, computed: the parent's
  /// value when it is a legacy one, `normal` otherwise.
  var initialJustifyItems: ItemAlignment {
    parent.style.justifyItems.isLegacy ? parent.style.justifyItems : .normal
  }

  private static func flowRelative(_ keyword: String) -> String {
    var words = keyword.split(separator: " ").map(String.init)
    switch words.last {
    case "flex-start": words[words.count - 1] = "flow-start"
    case "flex-end": words[words.count - 1] = "flow-end"
    default: break
    }
    return words.joined(separator: " ")
  }
}
