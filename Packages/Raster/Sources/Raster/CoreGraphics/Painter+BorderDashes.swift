import CoreGraphics
import DisplayList

/// Dashed and dotted border sides.
///
/// Like the other styles, these run inside the group `drawSides(of:)` sets
/// up. A side is a stroke along the middle of the band, trimmed to the
/// side's part of the box here and to the band by the group.
extension Painter {
  /// Dashes three times as long as the side is wide, a whole dash at each
  /// end, the gaps fitted between (`BorderPattern.dashed`).
  func paintDashes(_ side: BorderSide, of geometry: BorderGeometry) {
    let edge = geometry.border.edge(side)
    let middle = geometry.edge(inset: 0.5)
    let pattern = BorderPattern.dashed(length: middle.length(of: side), width: edge.width)
    context.saveGState()
    clipWithoutAntialiasing(to: geometry.region(of: side))
    context.setLineCap(.butt)
    // Wider than the band, so that a dash spans it even where a corner
    // joins sides of different widths. The group trims what sticks out.
    context.setLineWidth(2 * geometry.widestSide)
    context.setLineDash(phase: pattern.phase, lengths: pattern.lengths)
    stroke(BorderSideLine(outline: middle, side: side).path, color: edge.color)
    context.restoreGState()
  }

  /// Round dots as wide as the side, a whole dot at each end, spread
  /// evenly between (`BorderPattern.dotted`).
  func paintDots(_ side: BorderSide, of geometry: BorderGeometry) {
    let edge = geometry.border.edge(side)
    let middle = geometry.edge(inset: 0.5)
    let pattern = BorderPattern.dotted(length: middle.length(of: side), width: edge.width)
    context.saveGState()
    clipWithoutAntialiasing(to: geometry.region(of: side))
    // A dash of no length with round ends is a dot as wide as the line.
    context.setLineCap(.round)
    context.setLineWidth(edge.width)
    context.setLineDash(phase: pattern.phase, lengths: pattern.lengths)
    stroke(BorderSideLine(outline: middle, side: side).path, color: edge.color)
    context.restoreGState()
  }

  private func clipWithoutAntialiasing(to region: CGPath) {
    context.setShouldAntialias(false)
    context.addPath(region)
    context.clip()
    context.setShouldAntialias(true)
  }

  private func stroke(_ line: CGPath, color: Color) {
    context.setStrokeColor(color.coreGraphicsColor)
    context.addPath(line)
    context.strokePath()
  }
}

extension BorderGeometry {
  /// The width of the border's widest side.
  var widestSide: Double {
    BorderSide.allCases.map { border.edge($0).width }.max() ?? 0
  }
}
