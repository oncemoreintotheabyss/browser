import DisplayList
import Layout
import StyleOutput
import Typesetting

/// The lines CSS Text Decoration 3 draws with a run of text: its own
/// element's decorations and those propagated from its ancestors.
///
/// [Section 2.1](https://drafts.csswg.org/css-text-decor-3/#line-decoration):
/// "When specified on or propagated to an inline box, that box's text
/// decorations are applied to all its in-flow children, including text";
/// for a block container, "propagated to an anonymous inline box that wraps
/// all the in-flow inline-level children". They "are not propagated to any
/// out-of-flow descendants, nor to the contents of atomic inline-level
/// descendants such as inline blocks and inline tables". So the walk from
/// a text node up its ancestors collects decorations and stops after an
/// element that is an atomic inline, floats, or is absolutely positioned.
///
/// Each decorating box's lines take its own color, style, thickness, and
/// font, so they stay one consistent line across its descendants. Section
/// 2.1's painting order: underlines and overlines before the text,
/// line-throughs after it; outer boxes' lines before inner ones'.
struct TextDecorationPainter {
  let styledTree: StyledTree
  let textShaper: any GlyphRunShaping
  let snapping: PixelSnapping

  /// Which lines of the decorations to draw: those under the text, or
  /// those over it.
  enum Layer {
    case underText
    case overText
  }

  /// The styles of the boxes decorating `textNode`, outermost first.
  func decoratingStyles(of textNode: StyledNodeID) -> [ComputedStyle] {
    var styles: [ComputedStyle] = []
    var current = styledTree.parent(of: textNode)
    while let element = current {
      let style = styledTree.style(of: element)
      if !style.textDecorationLine.isNone {
        styles.append(style)
      }
      if Self.stopsPropagation(style) { break }
      current = styledTree.parent(of: element)
    }
    return styles.reversed()
  }

  /// The commands for one text fragment, whose box is `rectangle` (absolute)
  /// with its baseline at `baseline` (absolute).
  func commands(
    for styles: [ComputedStyle],
    rectangle: Rectangle,
    baseline: Double,
    layer: Layer
  ) -> [Command] {
    guard rectangle.size.width > 0 else { return [] }
    var commands: [Command] = []
    for style in styles {
      let metrics = textShaper.fontMetrics(of: style)
      let line = DecorationStroke(style: style, metrics: metrics)
      let span = (left: rectangle.origin.x, width: rectangle.size.width)
      switch layer {
      case .underText:
        if style.textDecorationLine.underline {
          commands += line.commands(center: baseline + line.underlineCenter, span: span, snapping)
        }
        if style.textDecorationLine.overline {
          let center = baseline - metrics.ascent + line.thickness / 2
          commands += line.commands(center: center, span: span, snapping)
        }
      case .overText:
        if style.textDecorationLine.lineThrough {
          let center = baseline - metrics.xHeight / 2
          commands += line.commands(center: center, span: span, snapping)
        }
      }
    }
    return commands
  }

  /// Whether decorations stop at this element: it is an atomic inline
  /// (`inline-block`, `inline-table`, and the like), floats, or is
  /// absolutely positioned. Its own decorations still apply to its text.
  static func stopsPropagation(_ style: ComputedStyle) -> Bool {
    if style.float != .none || style.position == .absolute || style.position == .fixed {
      return true
    }
    if case .box(.inline, let inside, _) = style.display, inside != .flow { return true }
    return false
  }
}
