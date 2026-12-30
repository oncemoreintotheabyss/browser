import DisplayList
import Layout
import StyleOutput

/// The boxes of the element that forms a box's containing block, in
/// absolute coordinates: what an `offset-path`'s coordinate box names. The
/// initial containing block has one box, the viewport.
struct ContainingBoxes {
  let borderBox: Rectangle
  let contentBox: Rectangle
  let paddingBox: Rectangle

  /// The style whose `border-radius` rounds the outline, if any.
  private let style: ComputedStyle?

  init(viewport: Rectangle) {
    borderBox = viewport
    contentBox = viewport
    paddingBox = viewport
    style = nil
  }

  init(placed: PlacedBox, style: ComputedStyle) {
    borderBox = placed.borderBox
    let content = placed.box.contentBox
    contentBox = Rectangle(
      origin: placed.parentOrigin.offset(by: content.origin), size: content.size)
    paddingBox = placed.paddingBox
    self.style = style
  }

  /// "In CSS contexts", the SVG boxes are the content box (`fill-box`) and
  /// the border box (`stroke-box`, `view-box`).
  func rectangle(of box: CoordinateBox) -> Rectangle {
    switch box {
    case .borderBox, .strokeBox, .viewBox: borderBox
    case .contentBox, .fillBox: contentBox
    case .paddingBox: paddingBox
    }
  }

  func cornerRadii(of rectangle: Rectangle) -> CornerRadii {
    style.map { CornerRadii(style: $0, borderBox: rectangle) } ?? .zero
  }
}
