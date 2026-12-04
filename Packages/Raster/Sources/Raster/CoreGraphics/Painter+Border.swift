import CoreGraphics
import DisplayList

/// Borders.
extension Painter {
  /// Draws a border as the band between the border box and the padding
  /// box.
  func draw(_ border: Border) {
    let geometry = BorderGeometry(border)
    let visible = BorderSide.allCases.map { border.edge($0) }.filter { $0.width > 0 }
    guard let first = visible.first else { return }

    let plain = visible.allSatisfy { $0.color == first.color && $0.style.isDrawnSolid }
    if plain {
      // One color all round and nothing but solid lines: no joins to cut,
      // so the band is filled whole.
      context.setFillColor(first.color.coreGraphicsColor)
      context.addPath(geometry.band)
      context.fillPath(using: .evenOdd)
    } else {
      drawSides(of: geometry)
    }
  }

  /// Draws sides that differ in color or style: paints each side's part of
  /// the box, off to one side, then lets only the band through.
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
    for side in BorderSide.allCases where geometry.border.edge(side).width > 0 {
      paint(side, of: geometry)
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

extension BorderStyle {
  /// Whether the style is, today, painted as one unbroken line in the
  /// side's own color.
  var isDrawnSolid: Bool {
    self == .solid || self == .dashed || self == .dotted
  }
}
