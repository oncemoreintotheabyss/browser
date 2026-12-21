import ConformanceRunner
import Foundation
import Testing

@testable import Infra

/// Infra's string operations, against `Tests/Fixtures/infra/Strings/operations.json`, a
/// home-grown row with `SubstringTests`' operations.
struct StringTests {
  static let file = "Strings/operations.json"

  static let transforms: [String: @Sendable (String) -> String] = [
    "asciiLowercase": { $0.asciiLowercased() },
    "asciiUppercase": { $0.asciiUppercased() },
    "normalizeNewlines": { $0.normalizingNewlines() },
    "stripAndCollapseASCIIWhitespace": { $0.strippingAndCollapsingASCIIWhitespace() },
    "stripLeadingAndTrailingASCIIWhitespace": { $0.strippingLeadingAndTrailingASCIIWhitespace() },
    "stripNewlines": { $0.strippingNewlines() },
  ]

  static let splits: [String: @Sendable (String) -> [String]] = [
    "splitOnASCIIWhitespace": { $0.splitOnASCIIWhitespace() },
    "splitOnCommas": { $0.splitOnCommas() },
  ]

  static let comparisons: [String: @Sendable (String, String) -> Bool] = [
    "asciiCaseInsensitive": { $0.isASCIICaseInsensitiveMatch($1) },
    "codeUnitLessThan": { $0.isCodeUnitLessThan($1) },
    "codeUnitPrefix": { $0.isCodeUnitPrefix(of: $1) },
    "codeUnitSuffix": { $0.isCodeUnitSuffix(of: $1) },
    "identical": { $0.isIdentical(to: $1) },
  ]

  static let predicates: [String: @Sendable (String) -> Bool] = [
    "asciiString": { $0.isASCIIString },
    "isomorphicString": { $0.isIsomorphicString },
  ]

  /// Every operation of the file: these, and `SubstringTests`'.
  static var checks: [String: HomeGrownRow.Check] {
    var checks = SubstringTests.checks
    for (operation, apply) in transforms {
      checks[operation] = { entry in
        let input = try #require(entry[0] as? String)
        return .comparing(expected: entry[1] as? String, actual: apply(input))
      }
    }
    for (operation, apply) in splits {
      checks[operation] = { entry in
        let input = try #require(entry[0] as? String)
        return .comparing(expected: entry[1] as? [String], actual: apply(input))
      }
    }
    for (operation, apply) in comparisons {
      checks[operation] = { entry in
        let pair = try #require(entry[0] as? [String])
        return .comparing(expected: entry[1] as? Bool, actual: apply(pair[0], pair[1]))
      }
    }
    for (operation, apply) in predicates {
      checks[operation] = { entry in
        let input = try #require(entry[0] as? String)
        return .comparing(expected: entry[1] as? Bool, actual: apply(input))
      }
    }
    checks["strictlySplit"] = { entry in
      let arguments = try #require(entry[0] as? [String])
      let delimiter = try #require(arguments[1].unicodeScalars.first)
      return .comparing(
        expected: entry[1] as? [String], actual: arguments[0].strictlySplit(on: delimiter))
    }
    return checks
  }

  @Test func checksEachOperationInTheFixtures() throws {
    let results = try HomeGrownRow.results(ofOperationsIn: Self.file, checks: Self.checks)
    try HomeGrownRow.check(Self.file, results)
  }

  @Test func collectingAdvancesThePositionPastWhatItCollected() {
    let scalars = "  abc12 x".unicodeScalars
    var position = scalars.startIndex
    scalars.skipASCIIWhitespace(from: &position)
    #expect(scalars.collect(from: &position, while: \.isASCIIAlpha) == "abc")
    #expect(scalars.collect(from: &position, while: \.isASCIIDigit) == "12")
    #expect(scalars.collect(from: &position, while: \.isASCIIDigit) == "")
    scalars.skipASCIIWhitespace(from: &position)
    #expect(scalars[position] == "x")
  }
}
