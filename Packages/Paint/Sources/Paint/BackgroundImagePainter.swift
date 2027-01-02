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
      guard
        let source = LayerSource(
          images[layer], in: styledTree, area: area.size, zoom: style.zoom)
      else { continue }
      for region in regions(of: layer) {
        commands += draws(source, in: region, layer: layer, area: area)
      }
    }
    return commands
  }

  /// Where a layer is painted: the painting area, or its `background-clip`.
  private func regions(of layer: Int) -> [BackgroundClipRegion] {
    guard let paintingArea else {
      return boxes.regions(of: Self.value(style.backgroundClip, layer))
    }
    return [.box(RoundedRectangle(rectangle: snapping.snap(paintingArea)))]
  }

  /// The copies of a layer's image that reach into one region of its clip,
  /// clipped to it; none when no copy does.
  private func draws(
    _ source: LayerSource,
    in region: BackgroundClipRegion,
    layer: Int,
    area: Rectangle
  ) -> [Command] {
    let tiling = BackgroundTiling(
      area: area,
      clip: region.bounds,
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
    guard !draws.isEmpty else { return [] }
    return region.clipping(draws)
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
