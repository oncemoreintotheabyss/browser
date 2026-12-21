import Foundation
import Testing

@testable import Infra

/// Infra's string operations, against `Tests/Fixtures/infra/Strings/operations.json`.
struct StringTests {
  static let file = "Strings/operations.json"

  static let transforms: [(operation: String, apply: @Sendable (String) -> String)] = [
    ("asciiLowercase", { $0.asciiLowercased() }),
    ("asciiUppercase", { $0.asciiUppercased() }),
    ("normalizeNewlines", { $0.normalizingNewlines() }),
    ("stripAndCollapseASCIIWhitespace", { $0.strippingAndCollapsingASCIIWhitespace() }),
    ("stripLeadingAndTrailingASCIIWhitespace", { $0.strippingLeadingAndTrailingASCIIWhitespace() }),
    ("stripNewlines", { $0.strippingNewlines() }),
  ]

  static let splits: [(operation: String, apply: @Sendable (String) -> [String])] = [
    ("splitOnASCIIWhitespace", { $0.splitOnASCIIWhitespace() }),
    ("splitOnCommas", { $0.splitOnCommas() }),
  ]

  static let comparisons: [(operation: String, apply: @Sendable (String, String) -> Bool)] = [
    ("asciiCaseInsensitive", { $0.isASCIICaseInsensitiveMatch($1) }),
    ("codeUnitLessThan", { $0.isCodeUnitLessThan($1) }),
    ("codeUnitPrefix", { $0.isCodeUnitPrefix(of: $1) }),
    ("codeUnitSuffix", { $0.isCodeUnitSuffix(of: $1) }),
    ("identical", { $0.isIdentical(to: $1) }),
  ]

  static let predicates: [(operation: String, apply: @Sendable (String) -> Bool)] = [
    ("asciiString", { $0.isASCIIString }),
    ("isomorphicString", { $0.isIsomorphicString }),
  ]

  @Test(arguments: transforms.map(\.operation))
  func transformsEachInput(operation: String) throws {
    let apply = try #require(Self.transforms.first { $0.operation == operation }).apply
    for entry in try Fixtures.cases(Self.file, operation: operation) {
      let input = try #require(entry[0] as? String)
      #expect(apply(input) == entry[1] as? String, "\(input.debugDescription)")
    }
  }

  @Test(arguments: predicates.map(\.operation))
  func classifiesEachInput(operation: String) throws {
    let apply = try #require(Self.predicates.first { $0.operation == operation }).apply
    for entry in try Fixtures.cases(Self.file, operation: operation) {
      let input = try #require(entry[0] as? String)
      #expect(apply(input) == entry[1] as? Bool, "\(input.debugDescription)")
    }
  }

  @Test(arguments: splits.map(\.operation))
  func splitsEachInput(operation: String) throws {
    let apply = try #require(Self.splits.first { $0.operation == operation }).apply
    for entry in try Fixtures.cases(Self.file, operation: operation) {
      let input = try #require(entry[0] as? String)
      #expect(apply(input) == entry[1] as? [String], "\(input.debugDescription)")
    }
  }

  @Test func strictlySplitsEachInputOnItsDelimiter() throws {
    for entry in try Fixtures.cases(Self.file, operation: "strictlySplit") {
      let arguments = try #require(entry[0] as? [String])
      let delimiter = try #require(arguments[1].unicodeScalars.first)
      #expect(arguments[0].strictlySplit(on: delimiter) == entry[1] as? [String], "\(arguments)")
    }
  }

  @Test(arguments: comparisons.map(\.operation))
  func comparesEachPair(operation: String) throws {
    let apply = try #require(Self.comparisons.first { $0.operation == operation }).apply
    for entry in try Fixtures.cases(Self.file, operation: operation) {
      let pair = try #require(entry[0] as? [String])
      #expect(apply(pair[0], pair[1]) == entry[1] as? Bool, "\(pair)")
    }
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
