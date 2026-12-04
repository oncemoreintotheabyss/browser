import DOM
import DocumentParser
import Foundation
import Style
import Testing

/// The element count `script/benchmark` asks for, or nil outside it.
enum BenchmarkSize {
  static var requestedElementCount: Int? {
    ProcessInfo.processInfo.environment["STYLE_BENCHMARK"].flatMap { Int($0) }
  }
}

/// How long styling a large page takes: `Tests/Fixtures/Benchmark/page.css`
/// against a generated, page-shaped document. Not part of the default test
/// run: `script/benchmark` runs it in a release build. See AGENT.md,
/// "Benchmark".
@Suite(.enabled(if: BenchmarkSize.requestedElementCount != nil))
struct StyleBenchmark {
  static let classCount = 40

  @Test
  func stylingALargePage() throws {
    let html = Self.page(elementCount: BenchmarkSize.requestedElementCount ?? 0)
    var document = DocumentTree()
    let root = document.parseDocument(html)
    let elementCount = document.dom.descendants(of: root).count {
      document.dom.kind(of: $0) == .element
    }
    let sheets = [Stylesheet.userAgentHTML, try Self.stylesheet()]
    let environment = MediaEnvironment(width: 1024, height: 768)
    let resolver = StyleResolver(stylesheets: sheets, environment: environment)
    print("\(elementCount) elements, \(resolver.ruleSet.selectorCount) selectors")

    var nodeCount = 0
    var best = Double.infinity
    for _ in 0..<5 {
      let start = ContinuousClock.now
      let styled = resolver.style(document.dom, document: root)
      let elapsed = ContinuousClock.now - start
      nodeCount = styled.tree.count
      best = min(
        best,
        Double(elapsed.components.attoseconds) / 1e15 + Double(elapsed.components.seconds) * 1000)
    }
    let perElement = best * 1_000_000 / Double(elementCount)
    print(
      String(format: "styled %d nodes in %.1f ms, %.0f ns per element", nodeCount, best, perElement)
    )
    #expect(nodeCount > elementCount)
  }

  /// The stylesheet, with each rule containing `{n}` repeated per class.
  static func stylesheet() throws -> Stylesheet {
    let text = try Fixtures.text("Benchmark/page.css")
    var expanded = ""
    for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
      guard line.contains("{n}") else {
        expanded += line + "\n"
        continue
      }
      for number in 0..<classCount {
        expanded += line.replacingOccurrences(of: "{n}", with: String(number)) + "\n"
      }
    }
    return Stylesheet(parsing: expanded, origin: .author)
  }

  /// A page of about `elementCount` elements: a header and navigation,
  /// then sections of articles with headings, paragraphs of text with
  /// links, spans, and emphasis, and lists; classes and IDs from a fixed
  /// pseudo-random sequence.
  static func page(elementCount: Int) -> String {
    var generator = SequenceGenerator()
    var html = "<!DOCTYPE html><html><head><title>Benchmark</title></head><body>"
    html += "<header><h1>Title</h1><nav class=\"nav\"><ul class=\"menu\">"
    for item in 0..<8 { html += "<li class=\"item\"><a href=\"/\(item)\">Item \(item)</a></li>" }
    html += "</ul></nav></header><main>"
    var count = 20
    var identifier = 0
    while count < elementCount {
      html += "<section class=\"c\(generator.next(classCount))\"><h2>Section</h2>"
      for _ in 0..<4 {
        identifier += 1
        html += "<article id=\"id\(identifier)\" class=\"post c\(generator.next(classCount))\">"
        html += "<h3>Heading</h3>"
        for _ in 0..<3 {
          let kind = generator.next(4) == 0 ? " data-kind=\"note\"" : ""
          html += "<p class=\"c\(generator.next(classCount))\"\(kind)>Some text with "
          html +=
            "<a href=\"https://example.com/\">a link</a>, <span>a span with <em>emphasis</em></span>"
          html += " and more text.</p>"
          count += 5
        }
        html += "<ul class=\"c\(generator.next(classCount))\">"
        for _ in 0..<3 { html += "<li><a href=\"/x\">entry</a> <span>note</span></li>" }
        html += "</ul></article>"
        count += 13
      }
      html += "</section>"
      count += 2
    }
    html +=
      "</main><footer class=\"footer\"><div class=\"links\"><a href=\"/\">Home</a></div></footer>"
    return html + "</body></html>"
  }

  /// A fixed sequence of pseudo-random numbers, so every run styles the
  /// same page.
  struct SequenceGenerator {
    var state: UInt64 = 0x2545_F491_4F6C_DD1D

    mutating func next(_ bound: Int) -> Int {
      state ^= state << 13
      state ^= state >> 7
      state ^= state << 17
      return Int(state % UInt64(bound))
    }
  }
}
