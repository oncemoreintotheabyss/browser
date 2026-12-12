import DOM
import Foundation
import Style
import Testing

/// web-platform-tests' CSS3 Selectors suite, `css/selectors/old-tests/
/// css3-modsel-*.xml`, run through the whole style stage.
///
/// Each file is an XHTML page with a `style` element. The page is read by
/// Foundation's `XMLParser` into an XML `DOMTree` and styled with the
/// user-agent stylesheet and its own `style` elements at 800 by 600. Then:
///
/// - A page with a script asserts computed colors
///   (`getComputedStyle(...).backgroundColor`); `TestScriptEvaluator` runs
///   it, knowing the few JavaScript forms these scripts use. Cases that use
///   anything else (`promise_test`, the CSSOM) fail and are listed.
/// - A reftest whose reference is a row of lime and unstyled paragraphs is
///   checked by `ReferenceBackgrounds`, one case named after the file.
/// - Other reftests need rendering and are not run.
struct CSS3SelectorsTests {
  static let folder = "css/selectors/old-tests"

  typealias Result = (name: String, failed: Bool)

  static var isVerbose: Bool {
    ProcessInfo.processInfo.environment["STYLE_WPT_VERBOSE"] != nil
  }

  /// The suite's files, by name in `folder`.
  static func files() throws -> [String] {
    let directory = ConformanceRatchet.suite.appending(path: folder)
    return try FileManager.default.contentsOfDirectory(atPath: directory.path)
      .filter { $0.hasPrefix("css3-modsel-") && $0.hasSuffix(".xml") }
      .sorted()
  }

  @Test
  func css3SelectorsSuiteMatchesExpectedFailures() throws {
    let directory = ConformanceRatchet.suite.appending(path: Self.folder)
    let files = try Self.files()
    #expect(!files.isEmpty, "run script/bootstrap to fetch web-platform-tests")
    let testFiles = try WPTRow.selectors.testFiles()
    var results: [String: [Result]] = [:]
    for file in files {
      let path = "\(Self.folder)/\(file)"
      if let cases = Self.run(directory.appending(path: file)) {
        results[path] = cases
      } else if testFiles.contains(path) {
        try WPTRow.selectors.reportNotRun(path)
      }
    }
    #expect(Set(results.keys).isSubset(of: testFiles))
    let cases = results.values.flatMap(\.self)
    let passing = cases.filter { !$0.failed }.count
    print(
      "wpt/\(Self.folder)/css3-modsel-*: \(passing) / \(cases.count) passing,"
        + " \(files.count - results.count) of \(files.count) files not run (reftests)")
    try WPTRow.selectors.report(results)
    try ConformanceRatchet.check(results)
  }

  /// Every case of one file and whether it failed, or nil for a reftest
  /// that is not run. A file that cannot be read, or whose script has no
  /// case, is one failing case named after the file.
  static func run(_ url: URL) -> [Result]? {
    let fileName = url.lastPathComponent
    let reader: XMLDocumentReader
    do {
      reader = try XMLDocumentReader(contentsOf: url)
    } catch {
      if isVerbose { print("\(fileName): unreadable: \(error)") }
      return [(fileName, true)]
    }
    let styled = StyleResolver.styleDocument(
      reader.tree,
      document: reader.document,
      environment: MediaEnvironment(width: 800, height: 600)
    )
    let script = script(of: reader)
    if script.isEmpty {
      return runReftest(fileName, reader, styled)
    }
    let statements = (try? TestScriptParser.statements(script)) ?? []
    let cases = TestScriptEvaluator.cases(statements)
    guard !cases.isEmpty else {
      if isVerbose { print("\(fileName): no test case in the script") }
      return [(fileName, true)]
    }
    let evaluator = TestScriptEvaluator(dom: reader.tree, document: reader.document, styled: styled)
    return cases.map { testCase in
      guard let body = testCase.body else { return (testCase.name, true) }
      do {
        try evaluator.run(body)
        return (testCase.name, false)
      } catch {
        if isVerbose { print("\(fileName): \(testCase.name): \(error)") }
        return (testCase.name, true)
      }
    }
  }

  private static func runReftest(
    _ fileName: String,
    _ reader: XMLDocumentReader,
    _ styled: StyledDocument
  ) -> [Result]? {
    guard
      let reference = ReferenceBackgrounds.reference(in: reader.tree, document: reader.document),
      let pattern = ReferenceBackgrounds.pattern(reference: reference)
    else { return nil }
    let mismatch = ReferenceBackgrounds.mismatch(
      pattern, tree: reader.tree, document: reader.document, styled: styled)
    if let mismatch, isVerbose { print("\(fileName): \(mismatch)") }
    return [(fileName, mismatch != nil)]
  }

  /// The text of the page's inline `script` elements, in order.
  private static func script(of reader: XMLDocumentReader) -> String {
    let tree = reader.tree
    return tree.descendants(of: reader.document)
      .filter {
        tree.kind(of: $0) == .element && tree.localName(of: $0) == "script"
          && tree.attribute(localName: "src", namespace: nil, of: $0) == nil
      }
      .map { tree.textContent(of: $0) ?? "" }
      .joined(separator: "\n")
  }
}
