import DisplayList
import StyleOutput

/// The radii of a radial gradient's ending shape.
///
/// [CSS Images 3, section 3.2.2](https://drafts.csswg.org/css-images-3/#radial-size):
/// `closest-side` and `farthest-side` touch the nearest or farthest side
/// (both axes for an ellipse, either for a circle); `closest-corner` and
/// `farthest-corner` pass through that corner, an ellipse keeping the
/// aspect ratio it would have for the matching `-side`, which makes it √2
/// times that ellipse.
struct RadialSize {
  let radii: Size

  init(shape: RadialGradient.Shape, size: RadialGradient.Size, center: Point, box: Rectangle) {
    let toSides = (
      left: center.x - box.origin.x, right: box.origin.x + box.size.width - center.x,
      top: center.y - box.origin.y, bottom: box.origin.y + box.size.height - center.y
    )
    let closest = Size(
      width: min(abs(toSides.left), abs(toSides.right)),
      height: min(abs(toSides.top), abs(toSides.bottom)))
    let farthest = Size(
      width: max(abs(toSides.left), abs(toSides.right)),
      height: max(abs(toSides.top), abs(toSides.bottom)))
    switch (size, shape) {
    case (.radius(let radius), _):
      radii = Size(width: radius, height: radius)
    case (.radii(let horizontal, let vertical), _):
      radii = Size(
        width: horizontal.resolved(against: box.size.width),
        height: vertical.resolved(against: box.size.height))
    case (.closestSide, .circle):
      let side = min(closest.width, closest.height)
      radii = Size(width: side, height: side)
    case (.farthestSide, .circle):
      let side = max(farthest.width, farthest.height)
      radii = Size(width: side, height: side)
    case (.closestCorner, .circle):
      let corner = (closest.width * closest.width + closest.height * closest.height).squareRoot()
      radii = Size(width: corner, height: corner)
    case (.farthestCorner, .circle):
      let corner =
        (farthest.width * farthest.width + farthest.height * farthest.height).squareRoot()
      radii = Size(width: corner, height: corner)
    case (.closestSide, .ellipse):
      radii = closest
    case (.farthestSide, .ellipse):
      radii = farthest
    case (.closestCorner, .ellipse):
      radii = Size(width: closest.width * 2.squareRoot(), height: closest.height * 2.squareRoot())
    case (.farthestCorner, .ellipse):
      radii = Size(width: farthest.width * 2.squareRoot(), height: farthest.height * 2.squareRoot())
    }
  }
}
