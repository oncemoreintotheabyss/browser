/// A scroll asked for with the keyboard: the arrows move by a line, page up
/// and down and space and shift-space by most of a viewport, home and end to
/// the ends.
enum KeyboardScroll: Equatable {
  case bottom
  case lineDown
  case lineUp
  case pageDown
  case pageUp
  case top

  /// How far an arrow moves, in CSS pixels, as in Chromium.
  static let lineHeight = 40.0

  /// The share of the viewport a page moves, as in Chromium, so a line or
  /// two of what was in view stays in view.
  static let pageShare = 0.875

  /// Where this scroll goes from `position`. The page limits the result to
  /// how far it scrolls, so `bottom` is infinity.
  func position(from position: Double, viewportHeight: Double) -> Double {
    switch self {
    case .bottom: .infinity
    case .lineDown: position + Self.lineHeight
    case .lineUp: position - Self.lineHeight
    case .pageDown: position + viewportHeight * Self.pageShare
    case .pageUp: position - viewportHeight * Self.pageShare
    case .top: 0
    }
  }

  /// Which snap positions this scroll may end at.
  var snappingIntent: PageSnapping.Intent {
    switch self {
    case .bottom, .top: .absolute
    case .lineDown, .lineUp: .step
    case .pageDown, .pageUp: .page
    }
  }
}
