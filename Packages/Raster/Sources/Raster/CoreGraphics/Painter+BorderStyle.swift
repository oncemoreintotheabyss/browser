import CoreGraphics
import DisplayList

/// How each border style paints one side.
///
/// All of this runs inside the group `drawSides(of:)` sets up: fills
/// replace what is under them, and the group is cut to the band afterward.
extension Painter {
  /// Paints a side's part of the box in the side's style.
  func paint(_ side: BorderSide, of geometry: BorderGeometry) {
    let edge = geometry.border.edge(side)
    let region = geometry.region(of: side)
    let light = edge.color
    let dark = edge.color.darkened
    // The 3D styles light the box from the top left.
    let sunken = side.facesTheLight ? dark : light
    let raised = side.facesTheLight ? light : dark

    switch edge.style {
    case .dashed: paintDashes(side, of: geometry)
    case .dotted: paintDots(side, of: geometry)
    case .solid: fill(region, color: light)
    case .double: paintDouble(region, of: geometry, edge: edge)
    case .groove: paintHalves(region, of: geometry, outer: sunken, inner: raised)
    case .inset: fill(region, color: sunken)
    case .outset: fill(region, color: raised)
    case .ridge: paintHalves(region, of: geometry, outer: raised, inner: sunken)
    }
  }

  /// Two lines and the gap between them, each a third of the width. A side
  /// too thin to show a gap is one solid line.
  private func paintDouble(_ region: CGPath, of geometry: BorderGeometry, edge: BorderEdge) {
    fill(region, color: edge.color)
    guard edge.width >= 3 else { return }

    let third = 1.0 / 3.0
    let gap = geometry.ring(from: third, to: 2 * third)
    fill(region, color: .transparent, within: gap, using: .evenOdd)
  }

  /// One color for the outer half of the width and another for the inner
  /// half.
  private func paintHalves(
    _ region: CGPath, of geometry: BorderGeometry, outer: Color, inner: Color
  ) {
    fill(region, color: outer)
    fill(region, color: inner, within: geometry.edge(inset: 0.5).path, using: .winding)
  }

  private func fill(_ region: CGPath, color: Color) {
    context.setFillColor(color.coreGraphicsColor)
    context.addPath(region)
    context.fillPath()
  }

  /// Fills the part of a side's region that is inside another shape. The
  /// shape's edge is antialiased; the region's, a join, is not.
  private func fill(
    _ region: CGPath, color: Color, within shape: CGPath, using rule: CGPathFillRule
  ) {
    context.saveGState()
    context.setShouldAntialias(true)
    context.addPath(shape)
    context.clip(using: rule)
    context.setShouldAntialias(false)
    fill(region, color: color)
    context.restoreGState()
  }
}

extension BorderSide {
  /// Whether the side is one of the two that the 3D styles treat as lit:
  /// the top and the left.
  var facesTheLight: Bool {
    self == .top || self == .left
  }
}

extension Color {
  /// The dark shade the 3D border styles pair with a color: two thirds of
  /// each component.
  var darkened: Color {
    let share = 2.0 / 3.0
    return Color(
      red: red * share,
      green: green * share,
      blue: blue * share,
      alpha: alpha,
      colorSpace: colorSpace
    )
  }
}
