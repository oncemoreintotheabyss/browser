import CoreGraphics
import CoreText
import DisplayList
import Foundation

/// Clipping to text: `background-clip: text`.
extension Painter {
  /// Clips to the union of the runs' glyph outlines, slanted and thickened as their fonts'
  /// synthesized styles draw them. A run whose font cannot be found adds nothing, so a clip
  /// with no outline in it leaves nothing to draw.
  func pushClip(_ glyphRuns: [GlyphRun]) {
    let path = CGMutablePath()
    for run in glyphRuns {
      addOutlines(of: run, to: path)
    }
    context.saveGState()
    if path.isEmpty {
      context.clip(to: CGRect.zero)
    } else {
      context.addPath(path)
      context.clip()
    }
    openScopes.append(.graphicsState)
  }

  private func addOutlines(of run: GlyphRun, to path: CGMutablePath) {
    guard let font = resolve(run.font) else { return }
    let slant = run.font.syntheticOblique ? Self.slant(about: run.origin.y) : .identity
    for glyph in run.glyphs {
      // Outlines are drawn `y` up; the flip turns them the right way up in a context whose
      // `y` grows downward.
      var placement = CGAffineTransform(
        a: 1, b: 0, c: 0, d: -1,
        tx: run.origin.x + glyph.position.x, ty: run.origin.y + glyph.position.y)
      guard let outline = CTFontCreatePathForGlyph(font, glyph.identifier, &placement) else {
        continue
      }
      path.addPath(outline, transform: slant)
      if run.font.syntheticBold {
        let stroke = outline.copy(
          strokingWithWidth: run.font.size * Self.syntheticBoldStrokeShare, lineCap: .round,
          lineJoin: .round, miterLimit: 10)
        path.addPath(stroke, transform: slant)
      }
    }
  }
}
