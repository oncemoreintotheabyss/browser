import Foundation
import HTMLParser
import Testing

/// The conformance ratchet for tree construction: every html5lib tree-construction test
/// either passes or is listed in
/// `Tests/Fixtures/ExpectedFailures/wpt/html/syntax/parsing/resources/<file>.txt`. A test that
/// fails without being listed is a regression; a listed test that passes must be taken off
/// the list. So the lists can only shrink.
///
/// A test passes when the tree built from the events is the expected tree. The number of
/// parse errors is not compared.
///
/// To rewrite the lists after making tests pass:
///
///     HTMLPARSER_UPDATE_EXPECTED_FAILURES=1 script/test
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
