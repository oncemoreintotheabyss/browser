import DisplayList
import Foundation
import Layout
import Paint
import Style
import Testing
import Typesetting

@testable import SwiftEngine

/// What a resize of `long.html` costs, stage by stage, at 900 by 700 and
/// 2x with the real text measurer. Not a check: it prints its numbers, and
/// runs only when `SWIFTENGINE_BENCHMARK` is set, in a release build:
///
///     SWIFTENGINE_BENCHMARK=1 swift test -c release -Xswiftc -enable-testing \
///       --filter ResizeBenchmark
@Suite(.enabled(if: ProcessInfo.processInfo.environment["SWIFTENGINE_BENCHMARK"] != nil))
struct ResizeBenchmark {
  private let scale = 2.0
  private let textMeasurer = TextMeasurer()

  @Test func renderingForANewWidth() async throws {
    let document = try await FixtureTransport.document("long.html")
    let tree = document.tree.dom
    let stylesheets =
      [Stylesheet.userAgentHTML]
      + DocumentStylesheets.authorStylesheets(in: tree, document: document.document)
    let size = Size(width: 900, height: 700)
    let environment = MediaEnvironment(width: size.width, height: size.height, resolution: scale)
    let styled = StyleResolver(
      stylesheets: stylesheets, environment: environment, textMeasurer: textMeasurer
    ).style(tree, document: document.document)
    let layout = DocumentLayout(viewport: size, textMeasurer: textMeasurer)
    let fragments = layout.fragmentTree(for: styled.tree)

    report("Style") {
      _ = StyleResolver(
        stylesheets: stylesheets, environment: environment, textMeasurer: textMeasurer
      ).style(tree, document: document.document)
    }
    reportLayout(of: styled, size: size)
    report("Text index") {
      _ = PageText(dom: tree, styledDocument: styled, fragmentTree: fragments)
    }
    report("Hit tester") { _ = HitTester(fragmentTree: fragments) }
    report("Paint") {
      _ = DocumentPainter(styledTree: styled.tree, scale: scale).displayList(for: fragments)
    }
    report("Whole render, new measurer") {
      _ = RenderedPage(
        document: document, viewport: size, scale: scale, textMeasurer: TextMeasurer())
    }
    var width = size.width
    report("Whole render at a new width, same measurer") {
      width -= 10
      _ = RenderedPage(
        document: document, viewport: Size(width: width, height: size.height), scale: scale,
        textMeasurer: textMeasurer)
    }
  }

  /// Layout alone: with a new measurer, at a new width with a warm one,
  /// and how much of it is breaking lines.
  private func reportLayout(of styled: StyledDocument, size: Size) {
    report("Layout, new measurer") {
      _ = DocumentLayout(viewport: size, textMeasurer: TextMeasurer()).fragmentTree(
        for: styled.tree)
    }
    var width = size.width
    report("Layout at a new width, same measurer") {
      width -= 10
      _ = DocumentLayout(
        viewport: Size(width: width, height: size.height), textMeasurer: textMeasurer
      )
      .fragmentTree(for: styled.tree)
    }
    let timing = TimingMeasurer()
    report("Layout, timed") {
      _ = DocumentLayout(viewport: size, textMeasurer: timing).fragmentTree(for: styled.tree)
    }
    print("Line breaking: \(timing.calls / 5) calls, \(timing.milliseconds / 5) ms a layout")
  }

  /// The best of five runs, so a stray stall does not count.
  private func report(_ name: String, _ work: () -> Void) {
    var best = Double.infinity
    for _ in 0..<5 {
      let start = ContinuousClock.now
      work()
      best = min(best, (ContinuousClock.now - start) / .milliseconds(1))
    }
    print("\(name): \(String(format: "%.1f", best)) ms")
  }
}

/// Forwards to the real measurer and adds up the time spent breaking lines.
final class TimingMeasurer: TextMeasuring, @unchecked Sendable {
  let measurer = TextMeasurer()
  var milliseconds = 0.0
  var calls = 0

  func lines(of paragraph: Paragraph, availableWidth: Double) -> [TextLine] {
    let start = ContinuousClock.now
    defer {
      milliseconds += (ContinuousClock.now - start) / .milliseconds(1)
      calls += 1
    }
    return measurer.lines(of: paragraph, availableWidth: availableWidth)
  }

  func metrics(of font: FontRequest) -> Typesetting.FontMetrics? { measurer.metrics(of: font) }
}
