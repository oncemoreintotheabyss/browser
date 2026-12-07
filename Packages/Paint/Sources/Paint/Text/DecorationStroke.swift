import DisplayList
import StyleOutput
import Typesetting

/// How one decorating box draws its lines: thickness, color, and style,
/// from its computed style and its font's metrics.
///
/// [CSS Text Decoration 4, sections 4.1 and 4.2](https://drafts.csswg.org/css-text-decor-4/#text-decoration-width-property):
/// `auto` and `from-font` thickness use the font's underline thickness
/// (`auto` may choose, and choosing the font's is what browsers do); an
/// underline sits where the font puts it, moved by `text-underline-offset`.
/// The thickness is at least one device pixel, so a thin line never
/// vanishes.
struct DecorationStroke {
  let thickness: Double
  let color: Color
  let style: TextDecorationStyle

  /// How far below the baseline the middle of an underline is.
  let underlineCenter: Double

  init(style computed: ComputedStyle, metrics: FontMetrics) {
    switch computed.textDecorationThickness {
    case .auto, .fromFont: thickness = metrics.underlineThickness
    case .length(let pixels): thickness = pixels
    }
    color = Color(computed.textDecorationColor.resolved(currentColor: computed.color))
    style = computed.textDecorationStyle
    let offset: Double
    switch computed.textUnderlineOffset {
    case .auto: offset = 0
    case .length(let pixels): offset = pixels
    }
    underlineCenter = metrics.underlinePosition + offset
  }

  /// The commands for a line whose middle is at `center` (absolute), from
  /// `span.left` for `span.width`.
  ///
  /// `solid` and `wavy` are one filled band (a wave is not drawn yet);
  /// `double` two bands a thickness apart; `dotted` and `dashed` a border
  /// side of that style, which Raster draws as dots or dashes along it.
  func commands(
    center: Double,
    span: (left: Double, width: Double),
    _ snapping: PixelSnapping
  ) -> [Command] {
    let minimum = 1 / snapping.scale
    let width = max(thickness, minimum)
    let band = { (middle: Double) -> Rectangle in
      let top = snapping.snap(middle - width / 2)
      let height = max(snapping.snap(middle + width / 2) - top, minimum)
      return Rectangle(left: span.left, top: top, width: span.width, height: height)
    }
    switch style {
    case .solid, .wavy:
      return [.fillRectangle(rectangle: band(center), color: color)]
    case .double:
      return [
        .fillRectangle(rectangle: band(center - width), color: color),
        .fillRectangle(rectangle: band(center + width), color: color),
      ]
    case .dashed, .dotted:
      let rectangle = band(center)
      let edge = BorderEdge(
        width: rectangle.size.height, color: color, style: style == .dashed ? .dashed : .dotted)
      return [
        .drawBorder(
          border: Border(
            outline: RoundedRectangle(rectangle: rectangle),
            top: edge, right: .none, bottom: .none, left: .none))
      ]
    }
  }
}
