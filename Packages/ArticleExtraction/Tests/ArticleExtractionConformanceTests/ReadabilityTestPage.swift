import ArticleExtraction
import ConformanceRunner
import Foundation
import WebURL

/// One of Mozilla's test pages: a page's source, and the article and metadata expected of it.
struct ReadabilityTestPage {
  static let suite = "readability"
  static let path = "test/test-pages"

  let name: String
  let expectedContent: String
  let expectedMetadata: ReadabilityMetadata
  let article: Article?

  /// The upstream test pages, and those with an expected-failure list, so that a list whose
  /// page left upstream is found.
  static func names(in folders: PackageFolders) throws -> [String] {
    let pages = folders.suites.appending(path: "\(suite)/\(path)")
    let upstream = try FileManager.default.contentsOfDirectory(
      atPath: pages.path(percentEncoded: false))
    let listed = try folders.listedPaths(inSuite: suite).map {
      String($0.split(separator: "/").last ?? "")
    }
    return Set(upstream + listed).sorted()
  }

  init(name: String, folders: PackageFolders) throws {
    self.name = name
    let folder = folders.suites.appending(path: "\(Self.suite)/\(Self.path)/\(name)")
    func read(_ file: String) throws -> Data { try Data(contentsOf: folder.appending(path: file)) }

    expectedContent = String(decoding: try read("expected.html"), as: UTF8.self)
    expectedMetadata = try JSONDecoder().decode(
      ReadabilityMetadata.self, from: read("expected-metadata.json"))
    // The address the expected files were made with.
    article = WebURL("http://fakehost/test/page.html").flatMap { url in
      (try? read("source.html")).flatMap {
        Article(extractedFrom: String(decoding: $0, as: UTF8.self), url: url)
      }
    }
  }

  var row: ReportRow {
    ReportRow(
      name: "mozilla readability", area: .html, suite: Self.suite, path: "\(Self.path)/\(name)")
  }

  var results: [CaseResult] {
    [CaseResult(id: "content", outcome: contentOutcome)]
      + expectedMetadata.results(comparedWith: article)
  }

  var wordsResult: CaseResult {
    CaseResult(id: "words", outcome: wordsOutcome)
  }

  private var contentOutcome: Outcome {
    guard let article else { return .fail(expected: "an article", actual: "none") }
    return .comparingFirstDifference(
      expected: ContentOutline(html: expectedContent).lines,
      actual: ContentOutline(html: article.content).lines)
  }

  private var wordsOutcome: Outcome {
    guard let article else { return .fail(expected: "an article", actual: "none") }
    return .comparingFirstDifference(
      expected: ContentWords(html: expectedContent).words,
      actual: ContentWords(html: article.content).words)
  }
}
