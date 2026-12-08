import Synchronization
import Testing

@testable import Typesetting

/// A measurer remembers each paragraph's width-independent analysis, so
/// breaking it again at another width (a resized window) does not shape it
/// again. The lines must be the same as a fresh measurer's.
@Suite struct ParagraphAnalysisCacheTests {
  static let font = FontRequest(families: [.named("Helvetica")], size: 16)
  static let paragraphs = [
    Paragraph(
      text: "The quick brown fox jumps over the lazy dog, and then it runs away.", font: font),
    Paragraph(text: "Mixed שלום עולם text\twith a tab and an\nforced break.", font: font),
  ]

  @Test(arguments: paragraphs)
  func linesAtEachWidthAreAFreshMeasurersLines(paragraph: Paragraph) {
    let measurer = TextMeasurer()
    for width in [120.0, 300, 120, 0, .infinity] {
      let lines = measurer.lines(of: paragraph, availableWidth: width)
      #expect(lines == TextMeasurer().lines(of: paragraph, availableWidth: width), "at \(width)")
    }
  }

  @Test func anAnalysisIsMadeOncePerParagraph() {
    let cache = ParagraphAnalysisCache(capacity: 8)
    let made = Mutex(0)
    let typesetter = ParagraphTypesetter(fontResolver: FontResolver(), shaper: TextShaper())
    for _ in 0..<3 {
      _ = cache.analysis(of: Self.paragraphs[0]) { paragraph in
        made.withLock { $0 += 1 }
        return typesetter.analysis(of: paragraph)
      }
    }
    #expect(made.withLock { $0 } == 1)
  }

  @Test func aFullCacheStartsOver() {
    let cache = ParagraphAnalysisCache(capacity: 1)
    let made = Mutex(0)
    let typesetter = ParagraphTypesetter(fontResolver: FontResolver(), shaper: TextShaper())
    for paragraph in Self.paragraphs + Self.paragraphs {
      _ = cache.analysis(of: paragraph) { paragraph in
        made.withLock { $0 += 1 }
        return typesetter.analysis(of: paragraph)
      }
    }
    #expect(made.withLock { $0 } == 4)
  }
}
