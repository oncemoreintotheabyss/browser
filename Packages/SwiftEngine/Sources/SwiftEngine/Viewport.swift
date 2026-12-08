import DisplayList

/// Where a page is shown: its size in CSS pixels (one point each) and the
/// display's device pixels per CSS pixel.
struct Viewport: Sendable, Equatable {
  var size: Size
  var scale: Double
}
