import CoreGraphics
import DisplayList

/// Borders.
extension Painter {
  /// Draws a border as the band between the border box and the padding
  /// box. Every style is drawn as a solid line for now.
  func draw(_ border: Border) {
    let geometry = BorderGeometry(border)
    let edges = [border.top, border.right, border.bottom, border.left]
    let colors = Set(edges.filter { $0.width > 0 }.map(\.color))

    if colors.count == 1, let color = colors.first {
      // One color all round: no joins to cut, so the band is filled whole.
      context.setFillColor(color.coreGraphicsColor)
      context.addPath(geometry.band)
      context.fillPath(using: .evenOdd)
    } else if !colors.isEmpty {
      drawSides(of: geometry)
    }
  }

  /// Draws sides of different colors: paints each side's part of the box
  /// in its color, off to one side, then lets only the band through.
  ///
  /// The band's antialiased edge is applied once, to the finished picture,
  /// so the border covers exactly what a border of one color would. Inside
  /// the picture the joins are cut without antialiasing and each side
  /// replaces what is under it: a pixel on a join goes wholly to one side
  /// (the later one in CSS order), and nothing shows through between two
  /// sides.
  private func drawSides(of geometry: BorderGeometry) {
    context.saveGState()
    context.addPath(geometry.band)
    context.clip(using: .evenOdd)
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    context.setShouldAntialias(false)
    context.setBlendMode(.copy)
    for side in BorderSide.allCases {
      let edge = geometry.border.edge(side)
      guard edge.width > 0 else { continue }

      context.setFillColor(edge.color.coreGraphicsColor)
      context.addPath(geometry.region(of: side))
      context.fillPath()
    }
    context.endTransparencyLayer()
    context.restoreGState()
  }
}

extension Border {
  func edge(_ side: BorderSide) -> BorderEdge {
    switch side {
    case .bottom: bottom
    case .left: left
    case .right: right
    case .top: top
    }
  }
}
