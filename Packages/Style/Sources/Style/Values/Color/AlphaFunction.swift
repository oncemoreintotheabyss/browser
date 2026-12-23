import CSSParser

/// `alpha(from <color> / [<alpha-value> | none])`: the origin color with
/// its alpha replaced, in the origin's own space. The one channel keyword
/// is `alpha`, the origin's alpha.
///
/// https://drafts.csswg.org/css-color-5/#relative-alpha
enum AlphaFunction {
  static func parse(_ function: CSSFunction) -> ColorValue? {
    let items = function.value.filter { !$0.isWhitespace }
    guard items.count == 4, case .identifier(let from) = items[0].tokenKind,
      from.lowercased() == "from", let origin = ColorParser.value(items[1]),
      items[2].tokenKind == .delimiter("/")
    else { return nil }
    let keywords: [String: Double?] = ["alpha": origin.alpha]
    guard let component = ColorFunction.Arguments.component(items[3], keywords) else {
      return nil
    }
    let alpha: Double?
    switch component {
    case .none: alpha = nil
    case .number(let number): alpha = ColorFunction.clampUnit(number)
    case .percentage(let percent): alpha = ColorFunction.clampUnit(percent / 100)
    case .angle: return nil
    }
    return ColorValue(
      space: origin.space, components: origin.components, alpha: alpha,
      isLegacy: origin.isLegacy)
  }
}
