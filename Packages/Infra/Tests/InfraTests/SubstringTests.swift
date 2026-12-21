import Foundation
import Testing

@testable import Infra

/// Infra's code point and code unit substrings, against
/// `Tests/Fixtures/infra/Strings/operations.json`.
struct SubstringTests {
  static let file = "Strings/operations.json"

  static let substrings: [(operation: String, apply: @Sendable (String, [Int]) -> String)] = [
    ("codePointSubstring", { $0.codePointSubstring(from: $1[0], length: $1[1]) }),
    ("codePointSubstringByPositions", { $0.codePointSubstring(from: $1[0], to: $1[1]) }),
    ("codePointSubstringToTheEnd", { $0.codePointSubstring(from: $1[0]) }),
    ("codeUnitSubstring", { $0.codeUnitSubstring(from: $1[0], length: $1[1]) }),
    ("codeUnitSubstringByPositions", { $0.codeUnitSubstring(from: $1[0], to: $1[1]) }),
    ("codeUnitSubstringToTheEnd", { $0.codeUnitSubstring(from: $1[0]) }),
  ]

  @Test(arguments: substrings.map(\.operation))
  func takesEachSubstring(operation: String) throws {
    let apply = try #require(Self.substrings.first { $0.operation == operation }).apply
    for entry in try Fixtures.cases(Self.file, operation: operation) {
      let arguments = try #require(entry[0] as? [Any])
      let input = try #require(arguments[0] as? String)
      let numbers = try arguments.dropFirst().map { try #require($0 as? Int) }
      #expect(apply(input, numbers) == entry[1] as? String, "\(arguments)")
    }
  }

  /// A `String` cannot hold a lone surrogate, so half of a surrogate pair comes out as U+FFFD
  /// rather than as the surrogate the standard gives.
  @Test func aCodeUnitSubstringThatSplitsASurrogatePairGivesTheReplacementCharacter() {
    #expect("👽".codeUnitSubstring(from: 0, length: 1).isIdentical(to: "\u{FFFD}"))
    #expect("👽".codeUnitSubstring(from: 1).isIdentical(to: "\u{FFFD}"))
    #expect("a👽".codeUnitSubstring(from: 0, to: 2).isIdentical(to: "a\u{FFFD}"))
  }
}
