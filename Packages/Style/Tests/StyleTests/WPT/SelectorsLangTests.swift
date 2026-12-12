import DOM
import DocumentParser
import Foundation
import Style
import Testing

/// web-platform-tests' `:lang()` and `[lang|=]` files,
/// `css/selectors/i18n/css3-selectors-lang-*.html`, run through the whole
/// style stage.
///
/// Each page sets a box's `width` with a rule whose selector matches or
/// not, and its script reads the box's `offsetWidth`. The page is parsed
/// by `DocumentParser`, styled with the user-agent stylesheet and its own
/// `style` elements at 800 by 600, and its script run by
/// `TestScriptEvaluator`, which reads `offsetWidth` from the computed
/// style (see its documentation).
struct SelectorsLangTests {
  static let folder = "css/selectors/i18n"

  static let fileNamePrefix = "css3-selectors-lang-"

  static let directory = ConformanceRatchet.suite.appending(path: folder)

  /// The names of the files run, sorted.
  static func files() throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: directory.path)
      .filter { $0.hasPrefix(fileNamePrefix) && $0.hasSuffix(".html") }
      .sorted()
  }

  @Test
  func langFilesMatchExpectedFailures() throws {
    let files = try Self.files()
    #expect(!files.isEmpty, "run script/bootstrap to fetch web-platform-tests")
    var results: [String: [CSS3SelectorsTests.Result]] = [:]
    for file in files {
      results["\(Self.folder)/\(file)"] = try Self.run(Self.directory.appending(path: file))
    }
    try WPTRow.selectorsLang.report(results)
    try ConformanceRatchet.check(results)
  }

  /// Every case of one page and whether it failed. A page whose script
  /// has no case is one failing case named after the file.
  static func run(_ url: URL) throws -> [CSS3SelectorsTests.Result] {
    let fileName = url.lastPathComponent
    var page = DocumentTree()
    let document = page.parseDocument(try String(contentsOf: url, encoding: .utf8))
    let tree = page.dom
    let styled = StyleResolver.styleDocument(
      tree, document: document, environment: MediaEnvironment(width: 800, height: 600))
    let script = tree.descendants(of: document)
      .filter {
        tree.localName(of: $0) == "script"
          && tree.attribute(localName: "src", namespace: nil, of: $0) == nil
      }
      .compactMap { tree.textContent(of: $0) }
      .joined(separator: "\n")
    let cases = TestScriptEvaluator.cases((try? TestScriptParser.statements(script)) ?? [])
    guard !cases.isEmpty else { return [(fileName, true)] }
    let evaluator = TestScriptEvaluator(dom: tree, document: document, styled: styled)
    return cases.map { testCase in
      guard let body = testCase.body else { return (testCase.name, true) }
      do {
        try evaluator.run(body)
        return (testCase.name, false)
      } catch {
        if CSS3SelectorsTests.isVerbose { print("\(fileName): \(testCase.name): \(error)") }
        return (testCase.name, true)
      }
    }
  }
}
