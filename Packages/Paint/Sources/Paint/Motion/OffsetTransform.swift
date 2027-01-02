import DisplayList
import Foundation
import StyleOutput

/// The transform that moves a box along its `offset-path`: a translation
/// that puts its anchor point on the path, then a rotation about it.
///
/// [Motion Path 1, section 2.7](https://drafts.csswg.org/motion-1/#calculating-the-offset-transform)
struct OffsetTransform {
  let style: ComputedStyle

  /// The box's own border box, where layout put it.
  let borderBox: Rectangle

  /// The boxes of the element that forms its containing block.
  let container: ContainingBoxes

  /// The transform, in the coordinates the boxes are in; nil without a path.
  var matrix: TransformMatrix? {
    guard case .path(let source, let box) = style.offsetPath else { return nil }
    let position = position(on: source, in: container.rectangle(of: box))
    let turn = style.offsetRotate.degrees + (style.offsetRotate.isAuto ? position.degrees : 0)
    let anchor = anchor
    return TransformMatrix.translation(across: position.point.x, down: position.point.y)
      .multiplied(
        by: TransformFunction.rotate(degrees: turn).matrix(referenceWidth: 0, referenceHeight: 0)
      )
      .multiplied(by: .translation(across: -anchor.x, down: -anchor.y))
  }

  /// The point of the box that is put on the path; `auto` is the transform
  /// origin.
  private var anchor: Point {
    guard case .position(let position) = style.offsetAnchor else {
      return BoxTransform.origin(of: borderBox, style: style)
    }
    return OffsetShapes(box: borderBox, startingPosition: nil).point(position)
  }

  private func position(on source: OffsetPathSource?, in box: Rectangle) -> MotionPath.Position {
    let shapes = OffsetShapes(box: box, startingPosition: startingPosition(in: box))
    switch source {
    case nil:
      return along(shapes.rounded(box, container.cornerRadii(of: box)))
    case .ray(let ray):
      return OffsetRayLine(ray: ray, shapes: shapes, borderBox: borderBox)
        .position(at: style.offsetDistance)
    case .shape(.path(let path)):
      // `path()` starts from the box itself, not the coordinate box: see
      // the decision.
      return along(ownShapes.path(of: .path(path)))
    case .shape(let shape):
      return along(shapes.path(of: shape))
    case .url:
      // "If the URL does not reference a shape element … this behaves as
      // path("m 0 0")", and SVG shapes are not drawn yet.
      return MotionPath.Position(point: borderBox.origin, degrees: 0)
    }
  }

  private var ownShapes: OffsetShapes { OffsetShapes(box: borderBox, startingPosition: nil) }

  private func along(_ path: MotionPath) -> MotionPath.Position {
    path.position(at: style.offsetDistance.resolved(against: path.length))
  }

  private func startingPosition(in box: Rectangle) -> Point? {
    switch style.offsetPosition {
    case .auto: borderBox.origin
    case .normal: nil
    case .position(let position):
      OffsetShapes(box: box, startingPosition: nil).point(position)
    }
  }
}
