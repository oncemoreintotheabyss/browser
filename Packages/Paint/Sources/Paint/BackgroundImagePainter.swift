import DisplayList
import Layout
import StyleOutput

/// The commands that paint a box's background image layers, bottom layer
/// first, each clipped to its `background-clip` box.
///
/// [CSS Backgrounds 3, section 2](https://drafts.csswg.org/css-backgrounds-3/#backgrounds):
/// "The number of comma-separated items defined by background-image
/// determines the number of background layers"; the other lists are
/// repeated or cut to match (section 2.1). Each image is sized
/// (`BackgroundTileSize`), placed in the positioning area by
/// `background-position`, and repeated (`BackgroundTiling`). Images the
/// tree has not loaded, and `none`, paint nothing.
struct BackgroundImagePainter {
  let styledTree: StyledTree
  let style: ComputedStyle
  let snapping: PixelSnapping

  /// The box's border, padding, and content boxes (absolute), for origins
  /// and clips.
  let boxes: BackgroundBoxes

  /// Where painting may reach: the box's clip box, or for the canvas, the
  /// whole canvas.
  var paintingArea: Rectangle?

  func commands() -> [Command] {
    guard hasEveryList else { return [] }
    var commands: [Command] = []
    let images = style.backgroundImage
    for layer in images.indices.reversed() {
      let area = boxes.rectangle(of: Self.value(style.backgroundOrigin, layer))
      guard let source = LayerSource(images[layer], in: styledTree, area: area.size) else {
        continue
      }
      guard
        let clip = paintingArea ?? boxes.rectangle(of: Self.value(style.backgroundClip, layer))
      else { continue }
      let tiling = BackgroundTiling(
        area: area,
        clip: clip,
        tile: BackgroundTileSize(
          size: Self.value(style.backgroundSize, layer),
          repeatStyle: Self.value(style.backgroundRepeat, layer),
          natural: source.natural,
          area: area.size
        ).size,
        position: BackgroundPosition(
          horizontal: Self.value(style.backgroundPositionX, layer),
          vertical: Self.value(style.backgroundPositionY, layer)),
        repeatStyle: Self.value(style.backgroundRepeat, layer)
      )
      let currentColor = style.color
      let draws = tiling.tiles().map { tile in source.command(drawing: tile, currentColor) }
      guard !draws.isEmpty else { continue }
      commands.append(.pushClip(rectangle: snapping.snap(clip)))
      commands += draws
      commands.append(.popClip)
    }
    return commands
  }

  /// A layer's value of a list property: "If a property doesn't have enough
  /// comma-separated values to match the number of layers, the UA must
  /// calculate its used value by repeating the list of values until there
  /// are enough." The list is not empty (``hasEveryList``).
  static func value<Value>(_ list: [Value], _ layer: Int) -> Value {
    list[layer % list.count]
  }

  /// Whether every layer list has a value. No stylesheet can empty one,
  /// but a styled tree read from JSON can, and then no image is painted.
  private var hasEveryList: Bool {
    !style.backgroundOrigin.isEmpty && !style.backgroundClip.isEmpty
      && !style.backgroundSize.isEmpty && !style.backgroundRepeat.isEmpty
      && !style.backgroundPositionX.isEmpty && !style.backgroundPositionY.isEmpty
  }
}
