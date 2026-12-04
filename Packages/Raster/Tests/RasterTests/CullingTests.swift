import CoreGraphics
import DisplayList
import Testing

@testable import Raster

/// Commands wholly outside what is left of the surface after transforms and
/// clips are skipped; anything that may reach into it is still drawn.
@Suite struct CullingTests {
  private let helvetica = Font(source: .installed(postScriptName: "Helvetica"), size: 20)

  private func glyphRun(at origin: Point) -> GlyphRun {
    GlyphRun(
      font: helvetica,
      origin: origin,
      glyphs: [
        Glyph(identifier: 36, position: Point(x: 0, y: 0)),
        Glyph(identifier: 37, position: Point(x: 30, y: 0)),
      ],
      color: .black
    )
  }

  @Test func aRectangleBoundsItsFill() {
    let rectangle = Rectangle(left: 10, top: 20, width: 30, height: 40)
    #expect(
      CommandBounds.bounds(of: .fillRectangle(rectangle: rectangle, color: .black))
        == CGRect(x: 10, y: 20, width: 30, height: 40))
  }

  @Test func aGlyphRunIsBoundedGenerouslyAroundItsGlyphs() throws {
    let command = Command.drawGlyphRun(glyphRun: glyphRun(at: Point(x: 100, y: 50)))
    let bounds = try #require(CommandBounds.bounds(of: command))
    // Three ems above the baseline, two below and to each side.
    #expect(bounds == CGRect(x: 60, y: -10, width: 30 + 80, height: 100))
  }

  @Test func scopesHaveNoBounds() {
    #expect(CommandBounds.bounds(of: .popClip) == nil)
  }

  @Test func textJustBelowTheSurfaceStillDrawsItsAscenders() throws {
    // The baseline is 10 pixels below a 40 pixel surface: the tops of the
    // capitals reach into it.
    let bitmap = try render(
      [.drawGlyphRun(glyphRun: glyphRun(at: Point(x: 5, y: 50)))], width: 80, height: 40)
    let alphas = stride(from: 3, to: bitmap.bytes.count, by: Bitmap.bytesPerPixel).map {
      bitmap.bytes[$0]
    }
    #expect(alphas.contains { $0 > 0 })
  }

  @Test func aFillMovedIntoTheSurfaceIsDrawn() throws {
    let moveUp = AffineTransform(
      scaleX: 1, shearY: 0, shearX: 0, scaleY: 1, translationX: 0, translationY: -1000)
    let bitmap = try render(
      [
        .pushTransform(transform: moveUp),
        .fill(left: 0, top: 1000, width: 4, height: 4, color: .red),
        .fill(left: 0, top: 10, width: 4, height: 4, color: .blue),
        .popTransform,
      ],
      width: 4, height: 4)
    #expect(bitmap.pixel(column: 0, row: 0) == .red)
    #expect(bitmap.pixel(column: 3, row: 3) == .red)
  }

  @Test func aFillOutsideAClipIsSkippedAndInsideIsDrawn() throws {
    let bitmap = try render(
      [
        .pushClip(rectangle: Rectangle(left: 0, top: 0, width: 2, height: 4)),
        .fill(left: 0, top: 0, width: 4, height: 4, color: .green),
        .fill(left: 3, top: 0, width: 1, height: 4, color: .red),
        .popClip,
      ],
      width: 4, height: 4)
    #expect(bitmap.pixel(column: 0, row: 0) == .green)
    #expect(bitmap.pixel(column: 3, row: 0) == .clear)
  }
}
