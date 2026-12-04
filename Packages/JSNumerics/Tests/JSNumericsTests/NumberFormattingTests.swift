import Foundation
import Testing

@testable import JSNumerics

/// Number.prototype.toFixed, toExponential and toPrecision.
@Suite struct NumberFormattingTests {
  /// `argument` is null for an undefined argument; `expected` is null where
  /// the specification throws a RangeError.
  struct Case: Decodable {
    let file: String?
    let number: String
    let argument: String?
    let expected: String?
  }

  private func check(path: String, _ format: (Double, Double?) -> String?) throws {
    let fixture = try Fixture<Case>(path)
    #expect(!fixture.cases.isEmpty)
    for testCase in fixture.cases {
      let input = try number(testCase.number)
      let argument = try testCase.argument.map { try number($0) }
      #expect(
        format(input, argument) == testCase.expected,
        "\(testCase.number) with \(testCase.argument ?? "undefined") from \(testCase.file ?? path)"
      )
    }
  }

  @Test(arguments: ["test262/number-to-fixed.json", "number-to-fixed.json"])
  func toFixedFixture(path: String) throws {
    try check(path: path) { numberToFixed($0, fractionDigits: $1 ?? 0) }
  }

  @Test(arguments: ["test262/number-to-exponential.json", "number-to-exponential.json"])
  func toExponentialFixture(path: String) throws {
    try check(path: path) { numberToExponential($0, fractionDigits: $1) }
  }

  @Test(arguments: ["test262/number-to-precision.json", "number-to-precision.json"])
  func toPrecisionFixture(path: String) throws {
    try check(path: path) { numberToPrecision($0, precision: $1) }
  }

  /// The C library prints the exact decimal expansion of a Double when asked
  /// for enough digits (no Double has more than 767), which makes it an
  /// independent check of the big-number arithmetic.
  @Test func exactDecimalAgreesWithTheCLibrary() {
    var generator = SplitMix64(seed: 60)
    for _ in 0..<3_000 {
      let input = abs(generator.nextDoubleWithRandomBits())
      guard input.isFinite, input != 0 else { continue }
      let expected = digitsAndExponent(cFormatted: String(format: "%.800e", input))
      let exact = ExactDecimal(input)
      let padding = [UInt8](repeating: 0, count: 801 - exact.digits.count)
      #expect(exact.digits + padding == expected.digits, "\(input)")
      #expect(exact.pointPosition - 1 == expected.exponent, "\(input)")
    }
  }

  /// The C library rounds an exact tie to even where ECMAScript rounds it
  /// up, so ties are left to the fixtures; everywhere else the two agree.
  @Test func toFixedAgreesWithTheCLibraryExceptOnTies() {
    var generator = SplitMix64(seed: 61)
    for _ in 0..<20_000 {
      // Magnitudes from 1e-30 to 1e21, where toFixed prints digits.
      let exponent = Double.random(in: -30...21, using: &generator)
      let sign = Bool.random(using: &generator) ? 1.0 : -1.0
      let input = sign * Double.random(in: 1..<10, using: &generator) * pow(10, exponent)
      guard abs(input) < 1e21 else { continue }
      let fractionDigits = Int.random(in: 0...100, using: &generator)
      let exact = ExactDecimal(abs(input))
      let isTie =
        exact.digits.count - exact.pointPosition == fractionDigits + 1 && exact.digits.last == 5
      guard !isTie else { continue }
      let expected = String(format: "%.\(fractionDigits)f", input)
      #expect(
        numberToFixed(input, fractionDigits: Double(fractionDigits)) == expected,
        "\(input) with \(fractionDigits)")
    }
  }

  @Test func toExponentialAndToPrecisionAgreeWithTheCLibraryExceptOnTies() {
    var generator = SplitMix64(seed: 62)
    for _ in 0..<5_000 {
      let input = generator.nextDoubleWithRandomBits()
      guard input.isFinite, input != 0 else { continue }
      let fractionDigits = Int.random(in: 0...100, using: &generator)
      let exact = ExactDecimal(abs(input))
      let isTie = exact.digits.count == fractionDigits + 2 && exact.digits.last == 5
      guard !isTie else { continue }
      let expected = digitsAndExponent(
        cFormatted: String(format: "%.\(fractionDigits)e", abs(input)))
      let sign = input < 0 ? "-" : ""
      let characters = expected.digits.map { digitCharacter($0) }
      let exponential = sign + exponentialNotation(digits: characters, exponent: expected.exponent)
      #expect(
        numberToExponential(input, fractionDigits: Double(fractionDigits)) == exponential,
        "\(input) with \(fractionDigits)")

      // toPrecision(p) has the digits of toExponential(p - 1), laid out by
      // the exponent.
      guard let precise = numberToPrecision(input, precision: Double(fractionDigits + 1)) else {
        #expect(fractionDigits == 100, "\(input) with \(fractionDigits + 1)")
        continue
      }
      let usesExponentialNotation = expected.exponent < -6 || expected.exponent > fractionDigits
      #expect(precise.contains("e") == usesExponentialNotation, "\(precise)")
      if usesExponentialNotation { #expect(precise == exponential) }
      let preciseDigits = precise.utf8.filter { $0 != UInt8(ascii: ".") && $0 != UInt8(ascii: "-") }
      if !usesExponentialNotation {
        let withoutLeadingZeros = Array(preciseDigits.drop { $0 == UInt8(ascii: "0") })
        #expect(withoutLeadingZeros == characters, "\(precise)")
        #expect(Double(precise) == Double(exponential), "\(precise)")
      }
    }
  }

  @Test func toExponentialWithoutDigitsUsesTheShortestDigits() {
    var generator = SplitMix64(seed: 63)
    for _ in 0..<100_000 {
      let input = generator.nextDoubleWithRandomBits()
      guard input.isFinite else { continue }
      let text = numberToExponential(input)
      #expect(text.flatMap { Double($0) } == input, "\(input)")
      #expect(text.map { stringToNumber($0.utf16) } == (input == 0 ? 0 : input), "\(input)")
    }
  }

  /// The significant digits and decimal exponent of what C's "%e" printed for
  /// a positive number, such as "1.2500e-03".
  private func digitsAndExponent(cFormatted text: String) -> (digits: [UInt8], exponent: Int) {
    let parts = text.split(separator: "e")
    let digits = parts[0].utf8.filter { $0 != UInt8(ascii: ".") }.map { $0 - UInt8(ascii: "0") }
    return (digits, Int(parts[1]) ?? 0)
  }
}
