import CSSParser
import StyleOutput

/// `contrast-color(<color>)`: white or black, whichever contrasts more with
/// the color. The spec leaves the contrast algorithm to the user agent;
/// this one is WCAG 2.1's contrast ratio of relative luminances, with the
/// color taken as opaque, and white on a tie.
///
/// https://drafts.csswg.org/css-color-5/#contrast-color
enum ContrastColor {
  static func parse(_ function: CSSFunction) -> ColorValue? {
    let items = function.value.filter { !$0.isWhitespace }
    guard items.count == 1, let color = ColorParser.value(items[0]) else { return nil }
    let luminance = relativeLuminance(of: color.absolute)
    let againstWhite = 1.05 / (luminance + 0.05)
    let againstBlack = (luminance + 0.05) / 0.05
    let white = AbsoluteColor(red: 1, green: 1, blue: 1, alpha: 1)
    let black = AbsoluteColor(red: 0, green: 0, blue: 0, alpha: 1)
    return ColorValue(againstWhite >= againstBlack ? white : black)
  }

  /// https://www.w3.org/TR/WCAG21/#dfn-relative-luminance
  private static func relativeLuminance(of color: AbsoluteColor) -> Double {
    let linear = ColorConversion.linearSRGB([color.red, color.green, color.blue])
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
  }
}
