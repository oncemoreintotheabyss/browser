import DisplayList
import Foundation
import Raster
import Testing
import Typesetting

/// Finding an installed font by name waits on the system's font daemon, so
/// it goes through Typesetting's `FontDaemon`, the process's one lock for
/// such calls (#617).
@Suite struct FontDaemonTests {
  @Test func findsInstalledFontsOnlyWhileTheFontDaemonIsFree() {
    let font = Font(source: .installed(postScriptName: "Helvetica"), size: 24)
    let commands: [Command] = [.drawGlyphRun(glyphRun: GlyphRunTests.run(font: font))]
    let drawn = DispatchSemaphore(value: 0)

    let drewWhileTheDaemonWasBusy = FontDaemon.ask {
      DispatchQueue.global().async {
        _ = try? render(commands, width: 40, height: 40)
        drawn.signal()
      }
      return drawn.wait(timeout: .now() + 0.5) == .success
    }
    if !drewWhileTheDaemonWasBusy { drawn.wait() }

    #expect(!drewWhileTheDaemonWasBusy)
  }
}
