import DOM
import DocumentParser
import Foundation
import Testing

/// Serializing a parsed document and parsing the result again gives the same tree, for every
/// input of the html5lib tree-construction tests, or the input is listed in
/// `Tests/ExpectedFailures/round-trip/<file>.txt`.
///
/// The standard says some trees do not survive the trip: the parser itself builds trees whose
/// markup it would read differently (a `form` inside a `div` inside a `form`, an `a` inside an
/// `a` through a `table`, a `p` holding a `ul`), and text that looks like markup inside a
/// comment or a raw text element. Those are what the lists hold, so a list entry is the
/// standard's behavior, not a bug; an unlisted failure is a serializer bug.
/// https://html.spec.whatwg.org/multipage/parsing.html#serialising-html-fragments
///
/// Fragment tests are left out: their context element is not in their markup, so a round trip
/// would need the context written back around it.
@Suite struct HTMLSerializationRoundTripTests {
  /// The html5lib-format tree of a document parsed from `html`, and its serialization.
  static func parse(_ html: String, isScriptingEnabled: Bool) -> (tree: String, html: String) {
    var tree = DocumentTree()
    let document = tree.parseDocument(html, isScriptingEnabled: isScriptingEnabled)
    let format = tree.html5libFormat(of: document)
    let serialized = tree.serializeHTMLFragment(
      of: document, isScriptingEnabled: isScriptingEnabled)
    return (format, serialized)
  }

  @Test(arguments: HTML5LibTreeConstructionTests.fileNames)
  func roundTrip(fileName: String) throws {
    let url = HTML5LibTreeConstructionTests.suiteFolder.appending(path: fileName)
    var failures: [String] = []
    var mismatches: [String] = []
    var total = 0
    for (index, testCase) in try HTML5LibTreeConstructionCase.load(from: url).enumerated()
    where testCase.fragmentContext == nil {
      for isScriptingEnabled in testCase.scriptingModes {
        total += 1
        let first = Self.parse(testCase.data, isScriptingEnabled: isScriptingEnabled)
        let second = Self.parse(first.html, isScriptingEnabled: isScriptingEnabled)
        guard first.tree != second.tree else { continue }
        let mode = isScriptingEnabled ? "script-on" : "script-off"
        let failure = "\(index) [\(mode)] \(testCase.summary)"
        failures.append(failure)
        mismatches.append("\(failure): serialized as\n\(first.html)\nreparsed as\n\(second.tree)")
      }
    }
    print("round trip \(fileName): \(total - failures.count)/\(total) survive")
    if ExpectedFailureList.isShowingFailures {
      print(mismatches.joined(separator: "\n"))
    }

    let list = ExpectedFailureList(suitePath: "round-trip", fileName: fileName)
    if ExpectedFailureList.isUpdating {
      try list.write(failures)
      return
    }
    let expected = list.read()
    let unexpectedFailures = zip(failures, mismatches).filter { !expected.contains($0.0) }.map(\.1)
    let unexpectedPasses = expected.subtracting(failures).sorted()
    #expect(unexpectedFailures.isEmpty, "\(fileName): does not round-trip but is not listed")
    #expect(unexpectedPasses.isEmpty, "\(fileName): round-trips, so remove from \(list.url.path())")
  }
}
