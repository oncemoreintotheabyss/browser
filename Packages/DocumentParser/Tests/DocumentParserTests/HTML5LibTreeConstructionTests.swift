import ConformanceRunner
import DOM
import DocumentParser
import Foundation
import Infra
import Testing

/// The conformance ratchet, on ConformanceRunner: every html5lib tree-construction test,
/// parsed into a real `DOMTree` and written back out in the suite's format, either passes or
/// is listed in `Tests/ExpectedFailures/wpt/html/syntax/parsing/resources/<file>.txt`.
///
/// Parse errors are not compared, as in the HTMLParser package.
@Suite struct HTML5LibTreeConstructionTests {
  static let suitePath = "wpt/html/syntax/parsing/resources"

  static let suiteFolder = ExpectedFailureList.packageFolder.appending(path: "Suites/\(suitePath)")

  static let fileNames: [String] = {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: suiteFolder.path())) ?? []
    return names.filter { $0.hasSuffix(".dat") }.sorted()
  }()

  @Test func suiteIsPresent() {
    #expect(!Self.fileNames.isEmpty, "Suites/wpt is missing: run script/bootstrap")
  }

  /// Context elements that start a fragment parser in each of its different ways.
  static let contexts: [(namespace: String, localName: String)] = [
    (String.htmlNamespace, "body"),
    (String.htmlNamespace, "colgroup"),
    (String.htmlNamespace, "frameset"),
    (String.htmlNamespace, "head"),
    (String.htmlNamespace, "html"),
    (String.htmlNamespace, "select"),
    (String.htmlNamespace, "table"),
    (String.htmlNamespace, "template"),
    (String.htmlNamespace, "tr"),
    (String.mathMLNamespace, "mi"),
    (String.svgNamespace, "svg"),
  ]

  /// Every input of the suite, parsed as a fragment into a real element in every kind of
  /// context, inside a `form` and a `select` so that form owners and `selectedcontent` are
  /// exercised. There is no expected tree; a debug build stops if the DOM refuses an
  /// insertion the parser asked for.
  @Test(arguments: fileNames)
  func fragmentsApplyInEveryContext(fileName: String) throws {
    let url = Self.suiteFolder.appending(path: fileName)
    var tree = DocumentTree()
    let document = tree.parseDocument(
      "<form><select><button><selectedcontent></selectedcontent></button><div></div></select>"
    )
    let host = try #require(tree.dom.elements(withTagName: "div", in: document).first)
    for testCase in try HTML5LibTreeConstructionCase.load(from: url) {
      for (namespace, localName) in Self.contexts {
        let context = tree.dom.createElement(
          localName: localName, namespace: namespace, in: document)
        try tree.dom.append(context, to: host)
        tree.parseFragment(testCase.data, into: context)
        tree.dom.remove(context)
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
        let mismatch = testCase.mismatch(isScriptingEnabled: isScriptingEnabled)
        results.append(
          CaseResult(
            id: "\(index) [\(mode)] \(testCase.summary)",
            outcome: mismatch.map { .fail(expected: "the expected tree", actual: $0) } ?? .pass))
      }
    }
    let row = ReportRow(
      name: "html5lib tree construction", area: .html, suite: "wpt",
      path: "html/syntax/parsing/resources/\(fileName)", spec: "html")
    let folders = PackageFolders(package: ExpectedFailureList.packageFolder)
    try Ratchet(row: row, folders: folders).check(results)
  }
}
