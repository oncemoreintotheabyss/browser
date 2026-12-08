import CoreGraphics

extension RoundedRectanglePath {
  /// How long a side is between the joins with its neighbors, for fitting
  /// a dash pattern: its straight part and half of each corner's curve.
  func length(of side: BorderSide) -> Double {
    let corners = corners(of: side)
    let span = side == .top || side == .bottom ? bounds.width : bounds.height
    let cornersAlong =
      side == .top || side == .bottom
      ? corners.first.width + corners.second.width
      : corners.first.height + corners.second.height
    return BorderPattern.length(
      straight: Double(span - cornersAlong), firstCorner: corners.first,
      secondCorner: corners.second)
  }

  /// The radii of the corners at the two ends of a side.
  private func corners(of side: BorderSide) -> (first: CGSize, second: CGSize) {
    switch side {
    case .top: (topLeft, topRight)
    case .right: (topRight, bottomRight)
    case .bottom: (bottomLeft, bottomRight)
    case .left: (topLeft, bottomLeft)
    }
  }
}
