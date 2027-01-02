import DisplayList

/// One part of the area a background layer is painted within: a box,
/// its corners rounded or not, or the glyphs of text inside a rectangle. A `background-clip` is one or
/// more of these (``BackgroundBoxes/regions(of:)``).
enum BackgroundClipRegion: Equatable {
  case box(RoundedRectangle)

  /// The glyphs of `glyphRuns`, where they are inside `bounds`.
  case glyphs(bounds: Rectangle, glyphRuns: [GlyphRun])

  /// The rectangle the region is inside: where a layer's images are
  /// positioned and repeated, and what a color fills.
  var bounds: Rectangle {
    switch self {
    case .box(let box): box.rectangle
    case .glyphs(let bounds, _): bounds
    }
  }

  /// The clips that limit drawing to the region, in the order they are
  /// pushed; each is closed by a ``DisplayList/Command/popClip``.
  var pushes: [Command] {
    switch self {
    case .box(let box):
      [
        box.isSquare
          ? .pushClip(rectangle: box.rectangle) : .pushRoundedClip(roundedRectangle: box)
      ]
    case .glyphs(let bounds, let glyphRuns):
      [.pushClip(rectangle: bounds), .pushGlyphClip(glyphRuns: glyphRuns)]
    }
  }

  /// `commands` drawn inside the region: its clips pushed, the commands,
  /// then the clips popped.
  func clipping(_ commands: [Command]) -> [Command] {
    let pushes = pushes
    return pushes + commands + Array(repeating: .popClip, count: pushes.count)
  }
}
