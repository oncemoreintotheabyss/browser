import DisplayList
import Testing

/// Pins the JSON shape of `pushGlyphClip`, as `glyph-clips.json` writes it.
@Suite struct GlyphClipTests {
  @Test func decodesTheRunsToClipTo() throws {
    let commands = try Fixture.glyphClips.displayList().commands
    let font = Font(source: .installed(postScriptName: "Helvetica"), size: 120)
    let second = GlyphRun(
      font: font, origin: Point(x: 220, y: 140), glyphs: [Glyph(identifier: 43, position: .zero)],
      color: .black)

    guard case .pushGlyphClip(let runs) = commands[1] else {
      Issue.record("expected a glyph clip, got \(commands[1])")
      return
    }
    #expect(runs.count == 2)
    #expect(runs[0].glyphs.map(\.identifier) == [43, 76])
    #expect(runs[1] == second)
    #expect(commands[3] == .popClip)
  }
}
