import ConformanceRunner
import Foundation
import JSNumerics
import Testing

@testable import Infra

/// Infra's JSON parsing and serializing, against `Tests/Fixtures/infra/JSON`, each file a
/// home-grown row.
struct JSONTests {
  /// Each case is `[input, value]`, the value tagged (`TaggedInfraValue`), or null for failure.
  @Test func parsesEachInputInTheFixtures() throws {
    let path = "JSON/parse.json"
    let results = HomeGrownRow.results(try Fixtures.cases(path)) { entry in
      let input = try #require(entry[0] as? String)
      let expected = entry[1] is NSNull ? nil : try TaggedInfraValue.value(entry[1])
      return .comparing(expected: expected, actual: InfraValue.parseJSONString(input))
    }
    try HomeGrownRow.check(path, results)
  }

  /// Each case is `[value, output]`, the value tagged (`TaggedInfraValue`), serialized both to
  /// a string and to bytes.
  @Test func serializesEachValueInTheFixtures() throws {
    let path = "JSON/serialize.json"
    let results = HomeGrownRow.results(try Fixtures.cases(path)) { entry in
      let value = try TaggedInfraValue.value(entry[0])
      let expected = try #require(entry[1] as? String)
      let string = value.serializeToJSONString { numberToString($0) }
      let bytes = value.serializeToJSONBytes { numberToString($0) }
      let expectedBytes = Array(expected.utf8)
      return .comparing(
        expected: [expectedBytes, expectedBytes], actual: [Array(string.utf8), bytes])
    }
    try HomeGrownRow.check(path, results)
  }

  /// Each case's input is parsed, serialized, and parsed again, which must give the same value.
  @Test func parsingWhatItSerializesGivesTheValueBack() throws {
    for entry in try Fixtures.cases("JSON/parse.json") where !(entry[1] is NSNull) {
      let value = try TaggedInfraValue.value(entry[1])
      // An infinity serializes as null.
      if case .number(let number) = value, !number.isFinite { continue }
      let serialized = value.serializeToJSONString { numberToString($0) }
      #expect(InfraValue.parseJSONString(serialized) == value, "\(serialized.debugDescription)")
    }
  }

  @Test func parsesNestingUpToItsLimitAndFailsPastIt() {
    let limit = InfraValue.maximumJSONDepth
    let deepest = String(repeating: "[", count: limit) + String(repeating: "]", count: limit)
    let tooDeep = "[" + deepest + "]"
    let value = InfraValue.parseJSONString(deepest)
    #expect(value?.serializeToJSONString { numberToString($0) } == deepest)
    #expect(InfraValue.parseJSONString(tooDeep) == nil)
  }
}
