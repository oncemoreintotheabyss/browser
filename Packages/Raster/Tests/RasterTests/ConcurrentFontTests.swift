import DisplayList
import Foundation
import Raster
import Testing

/// Many renders at once, each finding installed fonts by name, known and
/// unknown, so many font daemon calls are wanted at the same time. Before
/// they went through `FontDaemon`, this hung the test run 11 times in 25
/// (#1837).
@Suite struct ConcurrentFontTests {
  static let postScriptNames = [
    "ArialMT", "Courier", "Courier-Bold", "Geneva", "Georgia", "Helvetica", "Helvetica-Bold",
    "Menlo-Bold", "Menlo-Regular", "Times-Roman", "TimesNewRomanPSMT", "Verdana",
  ]

  @Test(arguments: 0..<32)
  func drawsWithManyFontsAtOnce(render index: Int) throws {
    var commands: [Command] = []
    for postScriptName in Self.postScriptNames {
      let unknown = "NoSuchFont-\(UUID().uuidString)"
      for name in [postScriptName, unknown] {
        let font = Font(source: .installed(postScriptName: name), size: Double(10 + index))
        commands.append(.drawGlyphRun(glyphRun: GlyphRunTests.run(font: font)))
      }
    }

    let bitmap = try render(commands, width: 40, height: 40)

    #expect(bitmap.count(of: .clear) < 1600)
  }
}
