import DisplayList

/// Where a page is shown: its size in CSS pixels (one point each) and the
/// display's device pixels per CSS pixel.
struct Viewport: Sendable, Equatable {
  var size: Size
  var scale: Double

  /// How much larger than its own size the page is shown: `size` and
  /// `scale` already count it.
  var zoom = 1.0

  /// How much of the view's top the title bar lies over, in the view's
  /// points, not counting the zoom.
  var topInset = 0.0
}
