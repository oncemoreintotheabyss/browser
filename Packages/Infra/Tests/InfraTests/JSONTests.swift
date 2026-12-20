import Foundation
import Testing

@testable import Infra

/// Infra's JSON parsing and serializing, against `Tests/Fixtures/JSON`.
struct JSONTests {
  /// Each case is `[input, value]`, the value tagged (`TaggedInfraValue`), or null for failure.
  @Test func parsesEachInputInTheFixtures() throws {
    for entry in try Fixtures.cases("JSON/parse.json") {
      let input = try #require(entry[0] as? String)
      let expected = entry[1] is NSNull ? nil : try TaggedInfraValue.value(entry[1])
      #expect(InfraValue.parseJSONString(input) == expected, "\(input.debugDescription)")
    }
  }

  @Test func parsesNestingUpToItsLimitAndFailsPastIt() {
    let limit = JSONTextParser.maximumDepth
    let deepest = String(repeating: "[", count: limit) + String(repeating: "]", count: limit)
    let tooDeep = "[" + deepest + "]"
    #expect(InfraValue.parseJSONString(deepest) != nil)
    #expect(InfraValue.parseJSONString(tooDeep) == nil)
  }
}
