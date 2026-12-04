import DisplayList

/// Rounds positions to whole device pixels.
///
/// Edges are rounded, not origins and sizes, so two boxes that touch still
/// touch after rounding and a box keeps its edges wherever it is drawn. A
/// background, its border, and its clip are rounded from the same edges, so
/// they agree. See "Box edges and baselines snap to device pixels" in
/// `AGENT.md`.
struct PixelSnapping: Sendable {
  /// Device pixels per CSS pixel.
  var scale: Double

  /// The nearest whole device pixel, in CSS pixels.
  func snap(_ value: Double) -> Double {
    (value * scale).rounded() / scale
  }

  /// The rectangle with each edge on its nearest whole device pixel.
  func snap(_ rectangle: Rectangle) -> Rectangle {
    let left = snap(rectangle.origin.x)
    let top = snap(rectangle.origin.y)
    let right = snap(rectangle.origin.x + rectangle.size.width)
    let bottom = snap(rectangle.origin.y + rectangle.size.height)
    return Rectangle(left: left, top: top, width: right - left, height: bottom - top)
  }
}
