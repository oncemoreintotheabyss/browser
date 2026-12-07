import CoreGraphics
import DisplayList

/// A rectangle that holds everything a drawing command may paint, in the
/// coordinates the command is given in, so that a command wholly outside
/// the surface or the clip can be skipped.
enum CommandBounds {
  /// How far a glyph may reach from its origin, in ems: above the
  /// baseline, and below it and to either side. Generous, since a glyph's
  /// real extent is not known without its outline; only a command wholly
  /// outside is skipped, so drawing too much costs little.
  static let emsAbove = 3.0
  static let emsBelowAndBeside = 2.0

  /// The bounds of a drawing command, or nil for a push or a pop.
  static func bounds(of command: Command) -> CGRect? {
    switch command {
    case .drawBorder(let border): CGRect(border.outline.rectangle)
    case .drawBoxShadow(let shadow): bounds(of: shadow)
    case .drawTextShadow(let glyphRun, let shadow):
      bounds(of: glyphRun).map { bounds in
        let reach = shadow.blur * 2
        return bounds.offsetBy(dx: shadow.offset.x, dy: shadow.offset.y)
          .insetBy(dx: -reach, dy: -reach)
      }
    case .drawGlyphRun(let glyphRun): bounds(of: glyphRun)
    case .drawImage(_, _, let destination): CGRect(destination)
    case .fillGradient(let rectangle, _): CGRect(rectangle)
    case .fillRectangle(let rectangle, _): CGRect(rectangle)
    case .fillRoundedRectangle(let roundedRectangle, _): CGRect(roundedRectangle.rectangle)
    default: nil
    }
  }

  /// An inner shadow stays inside its box; an outer one reaches as far as
  /// its spread, offset, and blur take it.
  private static func bounds(of shadow: BoxShadow) -> CGRect {
    let box = CGRect(shadow.box.rectangle)
    guard !shadow.isInset else { return box }
    let reach = shadow.blur * 2 + max(0, shadow.spread)
    return box.union(
      box.offsetBy(dx: shadow.offset.x, dy: shadow.offset.y).insetBy(dx: -reach, dy: -reach))
  }

  private static func bounds(of glyphRun: GlyphRun) -> CGRect? {
    // One pass without allocating: this runs for every run of every band.
    guard let first = glyphRun.glyphs.first?.position else { return nil }
    var left = first.x
    var right = first.x
    var top = first.y
    var bottom = first.y
    for glyph in glyphRun.glyphs {
      left = min(left, glyph.position.x)
      right = max(right, glyph.position.x)
      top = min(top, glyph.position.y)
      bottom = max(bottom, glyph.position.y)
    }
    left += glyphRun.origin.x
    right += glyphRun.origin.x
    top += glyphRun.origin.y
    bottom += glyphRun.origin.y
    let size = glyphRun.font.size
    let margin = size * emsBelowAndBeside
    return CGRect(
      x: left - margin,
      y: top - size * emsAbove,
      width: right - left + 2 * margin,
      height: bottom - top + size * emsAbove + margin
    )
  }
}
