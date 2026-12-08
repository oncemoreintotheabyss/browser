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

    let plain = visible.allSatisfy { $0.color == first.color && $0.style == .solid }
    if plain {
      // One color all round and nothing but solid lines: no joins to cut,
      // so the band is filled whole.
      context.setFillColor(first.color.coreGraphicsColor)
      context.addPath(geometry.band)
      context.fillPath(using: .evenOdd)
    } else if let colors = Self.fillColors(of: border) {
      drawFilledSides(of: geometry, colors: colors)
    } else {
      drawSides(of: geometry)
    }
  }

  /// Each visible side's one color, when every visible side is a single
  /// fill (`solid`, `inset`, `outset`), in CSS order; nil when one has a
  /// pattern or lines of its own.
  private static func fillColors(of border: Border) -> [(BorderSide, Color)]? {
    var colors: [(BorderSide, Color)] = []
    for side in BorderSide.allCases where border.edge(side).width > 0 {
      let edge = border.edge(side)
      switch edge.style {
      case .solid: colors.append((side, edge.color))
      case .inset: colors.append((side, side.facesTheLight ? edge.color.darkened : edge.color))
      case .outset: colors.append((side, side.facesTheLight ? edge.color : edge.color.darkened))
      default: return nil
      }
    }
    return colors
  }

  /// Draws sides that are each one fill, with antialiased joins: the first
  /// side's color fills the whole band, then each later side's part is
  /// filled over it, antialiased. A pixel on a join blends the two sides'
  /// colors, as in browsers, and since the band is already covered,
  /// nothing behind it shows through.
  private func drawFilledSides(of geometry: BorderGeometry, colors: [(BorderSide, Color)]) {
    guard let first = colors.first else { return }
    context.saveGState()
    context.addPath(geometry.band)
    context.clip(using: .evenOdd)
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    // The clip above antialiases the band's edges once; the base fill must
    // not do it again, or edge pixels come out lighter than one color's.
    context.setShouldAntialias(false)
    context.setFillColor(first.1.coreGraphicsColor)
    context.addPath(geometry.band)
    context.fillPath(using: .evenOdd)
    context.setShouldAntialias(true)
    for (side, color) in colors.dropFirst() {
      context.setFillColor(color.coreGraphicsColor)
      context.addPath(geometry.region(of: side))
      context.fillPath()
    }
    context.endTransparencyLayer()
    context.restoreGState()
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
