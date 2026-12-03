import Testing

@testable import JSNumerics

@Suite struct ParseFloatTests {
  struct Case: Decodable {
    let file: String?
    let string: String
    let expected: String?
    let sameAs: String?
  }

  @Test(arguments: ["test262/parse-float.json", "parse-float.json"])
  func fixture(path: String) throws {
    let fixture = try Fixture<Case>(path)
    #expect(!fixture.cases.isEmpty)
    for testCase in fixture.cases {
      let actual = parseFloat(testCase.string.utf16)
      let expected: Double
      if let sameAs = testCase.sameAs {
        expected = parseFloat(sameAs.utf16)
      } else {
        expected = try number(try #require(testCase.expected))
      }
      #expect(
        isSameValue(actual, expected),
        "\(testCase.string.debugDescription) gave \(actual), not \(expected); from \(testCase.file ?? path)"
      )
    }
  }

  /// test/built-ins/parseFloat/S15.1.2.3_A6.js: a code unit that is not a
  /// digit ends the number, whichever it is.
  @Test func anyCodeUnitThatIsNotADigitEndsTheNumber() {
    let prefix = Array("0.1e1".utf16)
    for codeUnit in UInt16.min...UInt16.max where !(0x30...0x39).contains(codeUnit) {
      #expect(parseFloat(prefix + [codeUnit]) == 1, "U+\(String(codeUnit, radix: 16))")
    }
  }

  /// test/built-ins/parseFloat/S15.1.2.3_A2_T10.js, and the same in
  /// StringToNumber and parseInt: every StrWhiteSpaceChar is skipped.
  @Test func skipsEveryKindOfWhiteSpace() {
    let whiteSpace: [UInt16] = [
      0x0009, 0x000A, 0x000B, 0x000C, 0x000D, 0x0020, 0x00A0, 0x1680, 0x2000, 0x2001, 0x2002,
      0x2003, 0x2004,
      0x2005, 0x2006, 0x2007, 0x2008, 0x2009, 0x200A, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000,
      0xFEFF,
    ]
    let digits = Array("1.5".utf16)
    for codeUnit in UInt16.min...UInt16.max where !(0x30...0x39).contains(codeUnit) {
      let padded = [codeUnit, codeUnit] + digits
      if whiteSpace.contains(codeUnit) {
        #expect(parseFloat(padded) == 1.5, "U+\(String(codeUnit, radix: 16))")
        #expect(parseInt(padded) == 1, "U+\(String(codeUnit, radix: 16))")
        #expect(stringToNumber(padded + [codeUnit]) == 1.5, "U+\(String(codeUnit, radix: 16))")
      } else {
        #expect(parseFloat(padded).isNaN, "U+\(String(codeUnit, radix: 16))")
        #expect(parseInt(padded).isNaN, "U+\(String(codeUnit, radix: 16))")
        #expect(stringToNumber(padded + [codeUnit]).isNaN, "U+\(String(codeUnit, radix: 16))")
      }
    }
  }

  @Test func readsNumberToStringOutputWhateverFollows() {
    var generator = SplitMix64(seed: 40)
    for _ in 0..<100_000 {
      let input = generator.nextDoubleWithRandomBits()
      guard !input.isNaN else { continue }
      let text = numberToString(input)
      let expected = input == 0 ? 0 : input
      #expect(parseFloat(text.utf16) == expected, "\(text)")
      #expect(parseFloat("\t \(text)px".utf16) == expected, "\(text)")
      #expect(parseFloat("\(text)e".utf16) == expected, "\(text)")
    }
  }
}
