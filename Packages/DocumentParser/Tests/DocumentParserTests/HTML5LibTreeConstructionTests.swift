import DOM
import DocumentParser
import Foundation
import Testing

/// The conformance ratchet: every html5lib tree-construction test, parsed into a real
/// `DOMTree` and written back out in the suite's format, either passes or is listed in
/// `Tests/ExpectedFailures/wpt/html/syntax/parsing/resources/<file>.txt`. A test that fails
/// without being listed is a regression; a listed test that passes must be taken off the
/// list. So the lists can only shrink.
///
/// Parse errors are not compared, as in the HTMLParser package.
///
/// To rewrite the lists after making tests pass:
///
///     DOCUMENTPARSER_UPDATE_EXPECTED_FAILURES=1 script/test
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
    (Namespace.html, "body"),
    (Namespace.html, "colgroup"),
    (Namespace.html, "frameset"),
    (Namespace.html, "head"),
    (Namespace.html, "html"),
    (Namespace.html, "select"),
    (Namespace.html, "table"),
    (Namespace.html, "template"),
    (Namespace.html, "tr"),
    (Namespace.mathML, "mi"),
    (Namespace.svg, "svg"),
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
    var failures: [String] = []
    var mismatches: [String] = []
    var total = 0
    for (index, testCase) in cases.enumerated() {
      for isScriptingEnabled in testCase.scriptingModes {
        total += 1
        if let mismatch = testCase.mismatch(isScriptingEnabled: isScriptingEnabled) {
          let mode = isScriptingEnabled ? "script-on" : "script-off"
          let failure = "\(index) [\(mode)] \(testCase.summary)"
          failures.append(failure)
          mismatches.append("\(failure): \(mismatch)")
        }
      }
    }
    print("html5lib tree-construction/\(fileName): \(total - failures.count)/\(total) passing")
    if ExpectedFailureList.isShowingFailures {
      print(mismatches.joined(separator: "\n"))
    }

    let list = ExpectedFailureList(suitePath: Self.suitePath, fileName: fileName)
    try ConformanceResult(
      name: "html5lib tree construction",
      area: .html,
      suite: "wpt",
      path: "html/syntax/parsing/resources/\(fileName)",
      passing: total - failures.count,
      total: total,
      upstreamTotal: total,
      expectedFailures: list.read().count
    ).write()
    if ExpectedFailureList.isUpdating {
      try list.write(failures)
      return
    }
    let expected = list.read()
    let unexpectedFailures = zip(failures, mismatches).filter { !expected.contains($0.0) }.map(\.1)
    let unexpectedPasses = expected.subtracting(failures).sorted()
    #expect(unexpectedFailures.isEmpty, "\(fileName): failing but not expected to")
    #expect(unexpectedPasses.isEmpty, "\(fileName): passing, so remove from \(list.url.path())")
  }
}
