import DisplayList
import Foundation
import Testing

/// A font's JSON: synthesized bold and oblique are written only when on.
@Suite struct FontTests {
  @Test func readsSyntheticStyles() throws {
    let runs = try Fixture.syntheticStyles.displayList().commands.compactMap { command in
      guard case .drawGlyphRun(let run) = command else { return nil as Font? }
      return run.font
    }

    #expect(runs.map(\.syntheticBold) == [false, true, false, true])
    #expect(runs.map(\.syntheticOblique) == [false, false, true, true])
  }

  @Test func leavesOutWhatIsNotSynthesized() throws {
    let plain = Font(source: .installed(postScriptName: "Helvetica"), size: 12)
    let json = String(decoding: try JSONEncoder().encode(plain), as: UTF8.self)

    #expect(!json.contains("synthetic"))
    var bold = plain
    bold.syntheticBold = true
    #expect(try JSONDecoder().decode(Font.self, from: JSONEncoder().encode(bold)) == bold)
  }
}
