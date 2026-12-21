import ConformanceRunner
import Foundation
import Testing

@testable import Infra

/// Infra's classes of code points, against `Tests/Fixtures/infra/CodePoints/classes.json`, a
/// home-grown row: each case is a code point and the names of every class it belongs to.
struct CodePointTests {
  static let classes: [(name: String, contains: @Sendable (Unicode.Scalar) -> Bool)] = [
    ("asciiAlpha", { $0.isASCIIAlpha }),
    ("asciiAlphanumeric", { $0.isASCIIAlphanumeric }),
    ("asciiDigit", { $0.isASCIIDigit }),
    ("asciiHexDigit", { $0.isASCIIHexDigit }),
    ("asciiLowerAlpha", { $0.isASCIILowerAlpha }),
    ("asciiLowerHexDigit", { $0.isASCIILowerHexDigit }),
    ("asciiTabOrNewline", { $0.isASCIITabOrNewline }),
    ("asciiUpperAlpha", { $0.isASCIIUpperAlpha }),
    ("asciiUpperHexDigit", { $0.isASCIIUpperHexDigit }),
    ("asciiWhitespace", { $0.isASCIIWhitespace }),
    ("c0Control", { $0.isC0Control }),
    ("c0ControlOrSpace", { $0.isC0ControlOrSpace }),
    ("control", { $0.isControl }),
    ("noncharacter", { $0.isNoncharacter }),
  ]

  @Test func eachCodePointIsInExactlyItsClasses() throws {
    let path = "CodePoints/classes.json"
    let results = HomeGrownRow.results(try Fixtures.cases(path)) { entry in
      let value = try #require(entry[0] as? Int)
      let scalar = try #require(Unicode.Scalar(UInt32(value)))
      let expected = try #require(entry[1] as? [String])
      let actual = Self.classes.filter { $0.contains(scalar) }.map(\.name)
      return .comparing(expected: expected, actual: actual)
    }
    try HomeGrownRow.check(path, results)
  }

  @Test func asciiCaseChangesOnlyASCIILetters() {
    #expect(Unicode.Scalar("A").asciiLowercased == "a")
    #expect(Unicode.Scalar("z").asciiUppercased == "Z")
    #expect(Unicode.Scalar("\u{212A}").asciiLowercased == "\u{212A}")
    #expect(Unicode.Scalar("@").asciiLowercased == "@")
  }
}
