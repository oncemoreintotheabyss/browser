import DisplayList

/// Where a page is shown: its size in CSS pixels (one point each) and the
/// display's device pixels per CSS pixel.
struct Viewport: Sendable, Equatable {
  /// What a page lays out for before its view has said how big it is.
  static let initial = Self(size: Size(width: 800, height: 600), scale: 1)

  var size: Size
  var scale: Double
}
