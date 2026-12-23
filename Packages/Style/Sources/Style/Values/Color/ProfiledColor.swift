import CSSParser
import Infra

/// A color in a color space that a color profile defines: `device-cmyk()`
/// (CSS Color 5, section 6) and `color()` in a custom color space named by
/// a `<dashed-ident>` (section 5). Its components are the profile's, as
/// many as it has, each clamped to [0, 1] (the spec clamps them at
/// computed-value time); nil is missing (`none`).
///
/// No profile is ever loaded here (see Decisions in AGENT.md), so
/// `device-cmyk()` becomes sRGB by the naive conversion of section 6.1,
/// and a custom color space is one that does not exist.
struct ProfiledColor: Hashable, Sendable {
  /// `device-cmyk`, or the custom color space's name, as written.
  var profile: String
  var components: [Double?]
  /// The alpha, from 0 to 1; nil is missing.
  var alpha: Double?

  /// The color, when `value` is a `device-cmyk()` or a `color()` in a
  /// custom color space.
  static func parse(_ value: CSSComponentValue) -> Self? {
    guard case .function(let function) = value else { return nil }
    switch function.name.asciiLowercased() {
    case "color": return custom(function)
    case "device-cmyk": return deviceCMYK(function)
    default: return nil
    }
  }

  /// Section 6: `device-cmyk( <number>#{4} )`, or `device-cmyk(
  /// <cmyk-component>{4} [ / [ <alpha-value> | none ] ]? )`.
  static func deviceCMYK(_ function: CSSFunction) -> Self? {
    let items = function.value.filter { !$0.isWhitespace }
    guard items.contains(where: { $0.tokenKind == .comma }) else {
      guard let (components, alpha) = modern(items[...]), components.count == 4 else {
        return nil
      }
      return Self(profile: "device-cmyk", components: components, alpha: alpha)
    }
    var components: [Double?] = []
    for (index, item) in items.enumerated() {
      if index % 2 == 1 {
        guard item.tokenKind == .comma else { return nil }
        continue
      }
      guard case .number(let number) = component(item) else { return nil }
      components.append(ColorFunction.clampUnit(number))
    }
    guard items.count == 7 else { return nil }
    return Self(profile: "device-cmyk", components: components, alpha: 1)
  }

  /// Section 5: `color( <dashed-ident> [ <number> | <percentage> | none ]+
  /// [ / [ <alpha-value> | none ] ]? )`. Relative color syntax needs the
  /// profile's `components` descriptor, so `from` is not allowed.
  static func custom(_ function: CSSFunction) -> Self? {
    var items = function.value.filter { !$0.isWhitespace }[...]
    guard case .identifier(let name) = items.popFirst()?.tokenKind, name.hasPrefix("--"),
      let (components, alpha) = modern(items), !components.isEmpty
    else { return nil }
    return Self(profile: name, components: components, alpha: alpha)
  }

  /// Section 6.1, "naively converting" CMYK to sRGB, with a missing
  /// component as zero; nil for a custom color space.
  var naiveSRGB: ColorValue? {
    guard profile == "device-cmyk" else { return nil }
    let values = components.map { $0 ?? 0 }
    let black = values[3]
    let channels: [Double?] = values.prefix(3).map { 1 - min(1, $0 * (1 - black) + black) }
    return ColorValue(space: .sRGB, components: channels, alpha: alpha, isLegacy: true)
  }

  /// Space-separated components, each a number, a percentage, or `none`,
  /// then an optional slash and alpha.
  private static func modern(_ items: ArraySlice<CSSComponentValue>) -> ([Double?], Double?)? {
    let slash = items.firstIndex { $0.tokenKind == .delimiter("/") }
    var components: [Double?] = []
    for item in items[..<(slash ?? items.endIndex)] {
      guard let value = component(item), let unit = unitValue(value) else { return nil }
      components.append(unit)
    }
    guard let slash else { return (components, 1) }
    guard slash + 2 == items.endIndex, let alpha = component(items[slash + 1]),
      let value = unitValue(alpha)
    else { return nil }
    return (components, value)
  }

  private static func component(_ item: CSSComponentValue) -> ColorFunction.Component? {
    ColorFunction.Arguments.component(item, [:])
  }

  /// A number, or a percentage of 1, clamped to [0, 1]; `.some(nil)` for
  /// `none`, and nil for an angle.
  private static func unitValue(_ component: ColorFunction.Component) -> Double?? {
    switch component {
    case .none: .some(nil)
    case .number(let number): ColorFunction.clampUnit(number)
    case .percentage(let percent): ColorFunction.clampUnit(percent / 100)
    case .angle: nil
    }
  }
}
