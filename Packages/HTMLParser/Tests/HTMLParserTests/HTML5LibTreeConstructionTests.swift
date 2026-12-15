import ConformanceRunner
import Foundation
import HTMLParser
import Testing

/// The conformance ratchet for tree construction, on ConformanceRunner: every html5lib
/// tree-construction test either passes or is listed in
/// `Tests/ExpectedFailures/wpt/html/syntax/parsing/resources/<file>.txt`.
///
/// A test passes when the tree built from the events is the expected tree. The number of
/// parse errors is not compared.
@Suite struct HTML5LibTreeConstructionTests {
  static let folders = PackageFolders(containing: #filePath)

  static let suiteFolder = folders.suites.appending(path: "wpt/html/syntax/parsing/resources")

  static let fileNames: [String] = {
    let path = suiteFolder.path(percentEncoded: false)
    let names = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
    return names.filter { $0.hasSuffix(".dat") }.sorted()
  }()

  @Test func suiteIsPresent() {
    #expect(!Self.fileNames.isEmpty, "Suites/wpt is missing: run script/bootstrap")
  }

  /// Context elements that start a fragment parser in each of its different ways.
  static let contexts: [HTMLFragmentContext] = [
    HTMLFragmentContext(localName: "body"),
    HTMLFragmentContext(localName: "caption"),
    HTMLFragmentContext(localName: "colgroup"),
    HTMLFragmentContext(localName: "div", hasFormAncestor: true),
    HTMLFragmentContext(localName: "frameset"),
    HTMLFragmentContext(localName: "head"),
    HTMLFragmentContext(localName: "html"),
    HTMLFragmentContext(localName: "select"),
    HTMLFragmentContext(localName: "table"),
    HTMLFragmentContext(localName: "tbody"),
    HTMLFragmentContext(localName: "td"),
    HTMLFragmentContext(localName: "template"),
    HTMLFragmentContext(localName: "tr"),
    HTMLFragmentContext(namespace: .mathML, localName: "mi"),
    HTMLFragmentContext(namespace: .svg, localName: "foreignObject"),
    HTMLFragmentContext(namespace: .svg, localName: "svg"),
  ]

  /// Every input of the suite, parsed as a fragment in every kind of context. There is no
  /// expected tree to compare with; what is checked is that the parser reaches the end and
  /// that the recorder can apply every event, which it refuses to do when an event names a
  /// node that does not exist or inserts a node that is already in the tree.
  @Test(arguments: fileNames)
  func eventsApplyInEveryContext(fileName: String) throws {
    let url = Self.suiteFolder.appending(path: fileName)
    for testCase in try HTML5LibTreeConstructionCase.load(from: url) {
      for context in Self.contexts {
        let builder = HTMLTreeBuilder(fragment: testCase.data, context: context)
        let recorder = try TreeRecorder.record(builder)
        #expect(recorder.isFinished)
      }
    }
  }

  @Test(arguments: fileNames)
  func conformance(fileName: String) throws {
    let url = Self.suiteFolder.appending(path: fileName)
    let cases = try HTML5LibTreeConstructionCase.load(from: url)
    var results: [CaseResult] = []
    for (index, testCase) in cases.enumerated() {
      for isScriptingEnabled in testCase.scriptingModes {
        let mode = isScriptingEnabled ? "script-on" : "script-off"
        results.append(
          CaseResult(
            id: "\(index) [\(mode)] \(testCase.summary)",
            outcome: testCase.outcome(isScriptingEnabled: isScriptingEnabled)))
      }
    }
    // Checked, not reported: DocumentParser reports this suite (see the Decisions).
    let row = ReportRow(
      name: "html5lib tree construction", area: .html, suite: "wpt",
      path: "html/syntax/parsing/resources/\(fileName)", spec: "html")
    var ratchet = Ratchet(row: row, folders: Self.folders)
    ratchet.isReported = false
    try ratchet.check(results)
  }
}
