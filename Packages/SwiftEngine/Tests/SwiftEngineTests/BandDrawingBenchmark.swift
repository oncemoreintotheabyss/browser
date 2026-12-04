import DisplayList
import Foundation
import Raster
import Testing
import Typesetting

@testable import SwiftEngine

/// How long each band of `long.html` takes to draw, at 900 by 700 and 2x
/// with the real text measurer. Not a check: it prints its numbers, and
/// runs only when `SWIFTENGINE_BENCHMARK` is set, in a release build:
///
///     SWIFTENGINE_BENCHMARK=1 swift test -c release -Xswiftc -enable-testing \
///       --filter BandDrawingBenchmark
@Suite(.enabled(if: ProcessInfo.processInfo.environment["SWIFTENGINE_BENCHMARK"] != nil))
struct BandDrawingBenchmark {
  private let scale = 2.0

  @Test func drawingEveryBand() async throws {
    let page = RenderedPage(
      document: try await FixtureTransport.document("long.html"),
      viewport: Size(width: 900, height: 700),
      scale: scale
    )
    let bands = PageBands(displayList: page.displayList, contentSize: page.contentSize)
    print("long.html: \(page.displayList.commands.count) commands, \(bands.count) bands")
    report("Warming up", bands: bands) { bands.displayList(ofBand: $0) }
    report("Whole list, moved up", bands: bands) { bands.displayList(ofBand: $0) }
    report("Culled before drawing", bands: bands) { culled(bands, band: $0) }
    report("Nothing", bands: bands) { _ in DisplayList(commands: []) }
  }

  /// The band's list with drawing commands outside the band left out, by
  /// their vertical extent only (the fixture has no transforms).
  private func culled(_ bands: PageBands, band index: Int) -> DisplayList {
    let top = Double(index) * PageBands.bandHeight
    let bottom = top + bands.size(ofBand: index).height
    let list = bands.displayList(ofBand: index)
    return DisplayList(
      commands: list.commands.filter { command in
        guard let extent = verticalExtent(of: command) else { return true }
        return extent.upperBound > top && extent.lowerBound < bottom
      })
  }

  private func verticalExtent(of command: Command) -> ClosedRange<Double>? {
    switch command {
    case .fillRectangle(let rectangle, _), .drawImage(_, _, let rectangle):
      rectangle.origin.y...(rectangle.origin.y + rectangle.size.height)
    case .drawBorder(let border):
      border.outline.rectangle.origin
        .y...(border.outline.rectangle.origin.y
        + border.outline.rectangle.size.height)
    case .drawGlyphRun(let run):
      (run.origin.y - 3 * run.font.size)...(run.origin.y + 2 * run.font.size)
    default: nil
    }
  }

  private func report(
    _ name: String,
    bands: PageBands,
    displayList: (Int) -> DisplayList
  ) {
    let rasterizer = CoreGraphicsRasterizer()
    let lists = (0..<bands.count).map(displayList)
    // Each band's best of five, so a stray stall does not count.
    var times = [Double](repeating: .infinity, count: bands.count)
    for _ in 0..<5 {
      for index in 0..<bands.count {
        let start = ContinuousClock.now
        let bitmap = try? rasterizer.render(
          lists[index], size: bands.size(ofBand: index), scale: scale)
        _ = try? bitmap?.makeImage()
        times[index] = min(times[index], (ContinuousClock.now - start) / .milliseconds(1))
      }
    }
    let total = times.reduce(0, +)
    let mean = total / Double(times.count)
    let slowest = times.max() ?? 0
    print(
      "\(name): total \(rounded(total)) ms, mean \(rounded(mean)) ms, slowest \(rounded(slowest)) ms"
    )
  }

  private func rounded(_ value: Double) -> String {
    String(format: "%.1f", value)
  }
}
