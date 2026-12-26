import DisplayList
import Layout
import StyleOutput

/// The commands that paint a box's background and border: steps 2.1 to 2.3
/// of [CSS 2, appendix E.2](https://drafts.csswg.org/css2/#painting-order)
/// for a block, and the same for each piece of an inline box.
///
/// [CSS Backgrounds 3, section 3.7](https://drafts.csswg.org/css-backgrounds-3/#background-clip):
/// the background is painted within the border box, the initial value of
/// `background-clip`, which the computed style does not have yet. Border
/// widths come from the fragment (they are used values, and a piece of a
/// broken inline box has none on its broken side); colors and line styles
/// from the style. Corners are rounded by `border-radius` (``CornerRadii``):
/// the background is a rounded fill and the border's outline is rounded.
struct BoxDecorations {
  let placed: PlacedBox
  let style: ComputedStyle
  let snapping: PixelSnapping

  /// Where the background images the style names were loaded.
  let styledTree: StyledTree

  /// The commands, in painting order: the outer box shadows, the background
  /// color, the background images from the bottom layer up, the inner box
  /// shadows, then the border.
  ///
  /// The color is painted within the bottom layer's `background-clip` box
  /// (CSS Backgrounds 3, section 2.2: "the background color is clipped
  /// according to the background-clip value associated with the bottom-most
  /// background image layer").
  ///
  /// [CSS Backgrounds 3, section 6.1](https://drafts.csswg.org/css-backgrounds-3/#shadow-layers):
  /// "The box-shadow property attaches one or more drop-shadows to the box
  /// [...] each layer is painted beneath the one after it, so the first
  /// shadow is on top"; outer shadows are drawn "below the background" and
  /// inner ones "above the background (both background color and image)
  /// but below the border".
  func commands(paintsBackground: Bool) -> [Command] {
    var commands: [Command] = []
    let borderBox = snapping.snap(placed.borderBox)
    let radii = CornerRadii(style: style, borderBox: borderBox)
    let shadows = style.boxShadow.reversed()
    commands += shadows.filter { !$0.isInset }.map { boxShadow($0, box: borderBox) }
    let boxes = BackgroundBoxes(placed: placed, snapping: snapping)
    if paintsBackground {
      let background = style.backgroundColor.resolved(currentColor: style.color)
      if background.alpha > 0,
        let colorBox = boxes.rectangle(of: style.backgroundClip.last ?? .borderBox),
        colorBox.size.width > 0, colorBox.size.height > 0
      {
        // Rounded only when clipped to the border box: the inner corners of
        // a padding or content box are not worked out yet.
        commands.append(
          radii.isZero || colorBox != borderBox
            ? .fillRectangle(rectangle: colorBox, color: Color(background))
            : .fillRoundedRectangle(
              roundedRectangle: radii.rounding(borderBox), color: Color(background)))
      }
      commands += BackgroundImagePainter(
        styledTree: styledTree, style: style, snapping: snapping, boxes: boxes
      ).commands()
    }
    let paddingBox = snapping.snap(placed.paddingBox)
    commands += shadows.filter(\.isInset).map { boxShadow($0, box: paddingBox) }
    if let border = border(outside: borderBox, radii: radii) {
      commands.append(.drawBorder(border: border))
    }
    return commands
  }

  /// One box shadow of this box, its color's `currentcolor` the box's
  /// `color`. The box's corners are square until `border-radius` reaches
  /// Paint.
  private func boxShadow(_ shadow: Shadow, box: Rectangle) -> Command {
    .drawBoxShadow(
      boxShadow: BoxShadow(
        box: RoundedRectangle(rectangle: box),
        offset: Point(x: shadow.offsetX, y: shadow.offsetY),
        blur: shadow.blur,
        spread: shadow.spread,
        color: Color(shadow.color.resolved(currentColor: style.color)),
        isInset: shadow.isInset
      ))
  }

  /// The border, with each side as wide as the distance between the
  /// snapped edges of the border box and the padding box, or nil when no
  /// side draws anything.
  private func border(outside borderBox: Rectangle, radii: CornerRadii) -> Border? {
    let paddingBox = snapping.snap(placed.paddingBox)
    let top = edge(
      width: paddingBox.origin.y - borderBox.origin.y,
      style: style.borderTopStyle,
      color: style.borderTopColor
    )
    let right = edge(
      width: borderBox.maxX - paddingBox.maxX,
      style: style.borderRightStyle,
      color: style.borderRightColor
    )
    let bottom = edge(
      width: borderBox.maxY - paddingBox.maxY,
      style: style.borderBottomStyle,
      color: style.borderBottomColor
    )
    let left = edge(
      width: paddingBox.origin.x - borderBox.origin.x,
      style: style.borderLeftStyle,
      color: style.borderLeftColor
    )
    let edges = [top, right, bottom, left]
    guard edges.contains(where: { $0.width > 0 && $0.color.alpha > 0 }) else { return nil }
    return Border(
      outline: radii.rounding(borderBox),
      top: top,
      right: right,
      bottom: bottom,
      left: left
    )
  }

  private func edge(width: Double, style lineStyle: LineStyle, color: StyleColor) -> BorderEdge {
    guard width > 0, let borderStyle = Self.borderStyle(for: lineStyle) else { return .none }
    return BorderEdge(
      width: width,
      color: Color(color.resolved(currentColor: style.color)),
      style: borderStyle
    )
  }

  /// The display list's style for a CSS line style. `none` and `hidden`
  /// draw nothing; the display list spells that as a width of 0.
  static func borderStyle(for lineStyle: LineStyle) -> BorderStyle? {
    switch lineStyle {
    case .dashed: .dashed
    case .dotted: .dotted
    case .double: .double
    case .groove: .groove
    case .hidden: nil
    case .inset: .inset
    case .none: nil
    case .outset: .outset
    case .ridge: .ridge
    case .solid: .solid
    }
  }
}

extension Rectangle {
  /// The right edge.
  var maxX: Double { origin.x + size.width }

  /// The bottom edge.
  var maxY: Double { origin.y + size.height }
}
