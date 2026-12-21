import ConformanceRunner
import Testing

@testable import Infra

/// The JSON text parser and QuoteJSONString as other value builders use them, against
/// `Tests/Fixtures/infra/JSON`, each file a home-grown row.
struct JSONTextTests {
  /// Each case is `[input, events]`, the calls a `RecordingJSONBuilder` records.
  @Test func callsTheBuilderInSourceOrder() throws {
    let path = "JSON/build.json"
    let results = HomeGrownRow.results(try Fixtures.cases(path)) { entry in
      let input = try #require(entry[0] as? String)
      let expected = try #require(entry[1] as? [String])
      var builder = RecordingJSONBuilder()
      try builder.parseJSONText(input.utf16, maximumDepth: 10)
      return .comparing(expected: expected, actual: builder.events)
    }
    try HomeGrownRow.check(path, results)
  }

  /// Each case is `[input, message, position]`.
  @Test func reportsWhyAndWhereATextIsNotJSON() throws {
    let path = "JSON/failures.json"
    let results = HomeGrownRow.results(try Fixtures.cases(path)) { entry in
      let input = try #require(entry[0] as? String)
      let message = try #require(entry[1] as? String)
      let position = try #require(entry[2] as? Int)
      let expected = JSONTextFailure(message: message, position: position)
      var builder = RecordingJSONBuilder()
      do {
        try builder.parseJSONText(input.utf16, maximumDepth: 10)
        return .fail(expected: String(describing: expected), actual: "parses")
      } catch {
        return .comparing(expected: expected, actual: error as? JSONTextFailure)
      }
    }
    try HomeGrownRow.check(path, results)
  }

  @Test func failsPastTheCallersDepth() {
    var builder = RecordingJSONBuilder()
    #expect(throws: JSONTextFailure(message: "JSON nested too deeply", position: 2)) {
      try builder.parseJSONText("[[[]]]".utf16, maximumDepth: 2)
    }
  }

  @Test func parsesNestingDeeperThanAThreadStackHolds() throws {
    let depth = 100_000
    let text = String(repeating: "[", count: depth) + String(repeating: "]", count: depth)
    var builder = RecordingJSONBuilder()
    try builder.parseJSONText(text.utf16, maximumDepth: depth)
    #expect(builder.events.count == 3 * depth - 1)
  }

  @Test func reportsTheBuildersFailureWhereTheListEnds() {
    var builder = ShortListBuilder()
    #expect(throws: JSONTextFailure(message: "Array too long", position: 7)) {
      try builder.parseJSONText("[1,2,3]".utf16, maximumDepth: 10)
    }
  }

  /// Each case is `[code units, quoted]`.
  @Test func quotesEachStringInTheFixtures() throws {
    let path = "JSON/quote.json"
    let results = HomeGrownRow.results(try Fixtures.cases(path)) { entry in
      let units = try Fixtures.codeUnits(entry[0])
      let expected = try #require(entry[1] as? String)
      return .comparing(expected: Array(expected.utf16), actual: units.quotedJSONString())
    }
    try HomeGrownRow.check(path, results)
  }
}

/// A builder whose lists hold at most two elements.
private struct ShortListBuilder: JSONValueBuilder {
  func makeBoolean(_ boolean: Bool, source: Range<Int>) {}
  func makeNull(source: Range<Int>) {}
  func makeNumber(_ number: Double, source: Range<Int>) {}
  func makeString(_ units: [UInt16], source: Range<Int>) {}
  func beginList() -> Int { 0 }
  func append(_ element: Void, to list: inout Int) { list += 1 }

  func endList(_ list: Int) throws(JSONBuildFailure) {
    guard list <= 2 else { throw JSONBuildFailure(message: "Array too long") }
  }

  func beginMap() {}
  func set(_ key: [UInt16], to value: Void, in map: inout Void) {}
  func endMap(_ map: Void) {}
}
