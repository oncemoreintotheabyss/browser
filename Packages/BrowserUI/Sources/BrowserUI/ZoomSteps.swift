/// The zoom levels Zoom In and Zoom Out step through.
enum ZoomSteps {
  static let levels = [0.5, 0.75, 0.9, 1, 1.1, 1.25, 1.5, 1.75, 2, 2.5, 3]

  /// The next level above `zoom`, or the largest.
  static func larger(than zoom: Double) -> Double {
    levels.first { $0 > zoom + 0.001 } ?? levels[levels.endIndex - 1]
  }

  /// The next level below `zoom`, or the smallest.
  static func smaller(than zoom: Double) -> Double {
    levels.last { $0 < zoom - 0.001 } ?? levels[0]
  }
}
