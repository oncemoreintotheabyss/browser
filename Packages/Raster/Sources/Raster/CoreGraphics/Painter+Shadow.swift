import CoreGraphics
import DisplayList

/// Box and text shadows.
///
/// CoreGraphics draws a shadow with whatever is drawn while one is set, so
/// the shape that casts it is drawn ``shadowCarrierDistance`` to the left,
/// far off any surface, and the shadow is offset back by as much: only the
/// shadow lands. A shadow's offset and blur are in device pixels, whatever
/// the transform, so they are converted from the list's coordinates. CSS's
/// blur radius is used as CoreGraphics' blur amount, as WebKit does.
extension Painter {
  static let shadowCarrierDistance = 100_000.0

  func draw(_ shadow: BoxShadow) {
    guard shadow.color.alpha > 0 else { return }
    let box = RoundedRectanglePath(shadow.box).path
    let reach = shadow.blur * 2 + abs(shadow.spread) + abs(shadow.offset.x) + abs(shadow.offset.y)
    let surround = CGRect(shadow.box.rectangle).insetBy(dx: -reach - 1, dy: -reach - 1)
    context.saveGState()
    defer { context.restoreGState() }
    if shadow.isInset {
      context.addPath(box)
      context.clip()
      let hole = RoundedRectanglePath(Self.grown(shadow.box, by: -shadow.spread)).path
      castShadow(shadow.offset, blur: shadow.blur, color: shadow.color) {
        let frame = CGMutablePath()
        frame.addRect(surround.offsetBy(dx: -shadow.offset.x, dy: -shadow.offset.y))
        frame.addPath(hole)
        context.addPath(frame)
        context.fillPath(using: .evenOdd)
      }
    } else {
      let outside = CGMutablePath()
      outside.addRect(surround)
      outside.addPath(box)
      context.addPath(outside)
      context.clip(using: .evenOdd)
      let caster = RoundedRectanglePath(Self.grown(shadow.box, by: shadow.spread)).path
      castShadow(shadow.offset, blur: shadow.blur, color: shadow.color) {
        context.addPath(caster)
        context.fillPath()
      }
    }
  }

  func draw(_ glyphRun: GlyphRun, shadow: TextShadow) {
    guard shadow.color.alpha > 0 else { return }
    var opaque = glyphRun
    opaque.color = Color(red: 0, green: 0, blue: 0)
    context.saveGState()
    defer { context.restoreGState() }
    castShadow(shadow.offset, blur: shadow.blur, color: shadow.color) {
      draw(opaque)
    }
  }

  /// Runs `drawCaster` far to the left with a shadow set that lands
  /// `offset` from where it would have been.
  private func castShadow(
    _ offset: Point,
    blur: Double,
    color: Color,
    _ drawCaster: () -> Void
  ) {
    let distance = Self.shadowCarrierDistance
    // A bitmap context's device space has `y` up, but CoreGraphics applies
    // a shadow offset as if `y` grew downward there (seen in the reference
    // images: an offset converted as is cast its shadow upward), so the
    // vertical part is turned back.
    let converted = context.convertToDeviceSpace(
      CGSize(width: offset.x + distance, height: offset.y))
    let deviceOffset = CGSize(width: converted.width, height: -converted.height)
    let deviceBlur = abs(context.convertToDeviceSpace(CGSize(width: blur, height: 0)).width)
    context.setShadow(offset: deviceOffset, blur: deviceBlur, color: color.coreGraphicsColor)
    context.translateBy(x: -distance, y: 0)
    drawCaster()
    context.translateBy(x: distance, y: 0)
  }

  /// A rounded rectangle grown by `distance` on every side (shrunk when it
  /// is negative), its corner radii with it: CSS Backgrounds 3, section
  /// 6.1.1, for a spread. A square corner stays square.
  static func grown(_ rounded: RoundedRectangle, by distance: Double) -> RoundedRectangle {
    let rectangle = rounded.rectangle
    func corner(_ radii: Size) -> Size {
      guard radii.width > 0 || radii.height > 0 else { return radii }
      return Size(width: max(0, radii.width + distance), height: max(0, radii.height + distance))
    }
    return RoundedRectangle(
      rectangle: Rectangle(
        left: rectangle.origin.x - distance,
        top: rectangle.origin.y - distance,
        width: max(0, rectangle.size.width + 2 * distance),
        height: max(0, rectangle.size.height + 2 * distance)),
      topLeft: corner(rounded.topLeft),
      topRight: corner(rounded.topRight),
      bottomRight: corner(rounded.bottomRight),
      bottomLeft: corner(rounded.bottomLeft)
    )
  }
}
