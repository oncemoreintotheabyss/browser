import DisplayList

/// A page's display list cut into horizontal bands of the full width, each
/// drawn on its own surface.
///
/// A surface may be at most 16,384 device pixels on a side, which a long
/// page passes at 2x; and drawing the whole page for every change is
/// wasted on the parts off screen. Each band draws the whole list moved up
/// by the band's top, and the surface clips the rest.
struct PageBands {
  /// The height of a band in CSS pixels. Whole, so a band's edges stay on
  /// device pixels at any whole scale.
  static let bandHeight = 1024.0

  let displayList: DisplayList
  let contentSize: Size

  var count: Int {
    max(1, Int((contentSize.height / Self.bandHeight).rounded(.up)))
  }

  /// The size of the band at `index`: the last one is shorter.
  func size(ofBand index: Int) -> Size {
    let top = Double(index) * Self.bandHeight
    return Size(width: contentSize.width, height: min(Self.bandHeight, contentSize.height - top))
  }

  /// The list to draw for the band at `index`, in the band's coordinates.
  func displayList(ofBand index: Int) -> DisplayList {
    let top = Double(index) * Self.bandHeight
    guard top > 0 else { return displayList }
    let moveUp = AffineTransform(
      scaleX: 1, shearY: 0, shearX: 0, scaleY: 1, translationX: 0, translationY: -top)
    return DisplayList(
      commands: [.pushTransform(transform: moveUp)] + displayList.commands + [.popTransform]
    )
  }
}
