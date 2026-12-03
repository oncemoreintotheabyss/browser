import Testing

@testable import JSNumerics

/// Number::toString with a radix other than the default.
@Suite struct RadixToStringTests {
  struct Case: Decodable {
    let file: String?
    let number: String
    let argument: String?
    let expected: String
  }

  @Test(arguments: ["test262/number-to-string-radix.json", "number-to-string-radix.json"])
  func fixture(path: String) throws {
    let fixture = try Fixture<Case>(path)
    #expect(!fixture.cases.isEmpty)
    for testCase in fixture.cases {
      let input = try number(testCase.number)
      let radix = try testCase.argument.map { Int(try number($0)) } ?? 10
      #expect(
        numberToString(input, radix: radix) == testCase.expected,
        "\(testCase.number) in radix \(radix) from \(testCase.file ?? path)"
      )
    }
  }

  /// test/built-ins/Number/prototype/toString/a-z.js
  @Test func lettersStandForTheDigitsFromTenUp() {
    for radix in 11...36 {
      for digit in 10..<radix {
        let letter = String(Character(Unicode.Scalar(UInt8(digit + 87))))
        #expect(numberToString(Double(digit), radix: radix) == letter)
      }
    }
  }

  /// The generic algorithm, asked for radix 10, must find the digits Swift's
  /// `description` has: two independent implementations of the same
  /// definition, including which digits are closest to the value.
  @Test func radixTenDigitsAgreeWithSwiftDescription() {
    var generator = SplitMix64(seed: 70)
    for _ in 0..<5_000 {
      let input = abs(generator.nextDoubleWithRandomBits())
      guard input.isFinite, input != 0 else { continue }
      #expect(shortestDigits(of: input, radix: 10) == shortestDecimalDigits(of: input), "\(input)")
    }
  }

  @Test func radixTenDigitsAgreeWithSwiftDescriptionAtTheEdges() {
    let edges: [Double] = [
      .leastNonzeroMagnitude, .leastNormalMagnitude, .leastNormalMagnitude.nextDown,
      .greatestFiniteMagnitude, 1, 1.0.nextUp, 1.0.nextDown, 2, 9_007_199_254_740_992,
      9_007_199_254_740_994, 1e21, 1e22, 1e23, 0.1, 0.5, 1e-7, 1.2345678901234568e20,
    ]
    for input in edges {
      #expect(shortestDigits(of: input, radix: 10) == shortestDecimalDigits(of: input), "\(input)")
    }
    for exponent in -1074...1023 {
      let input = Double(sign: .plus, exponent: exponent, significand: 1)
      #expect(
        shortestDigits(of: input, radix: 10) == shortestDecimalDigits(of: input), "2^\(exponent)")
    }
  }

  /// In a radix that is a power of two every Number has a finite expansion,
  /// and nothing shorter identifies it, so the digits must add up to exactly
  /// the Number. Each partial sum is a prefix of its bits, so the sum is exact.
  @Test func powerOfTwoRadixesWriteTheExactValue() {
    var generator = SplitMix64(seed: 71)
    for _ in 0..<1_000 {
      let input = abs(generator.nextDoubleWithRandomBits())
      guard input.isFinite, input != 0 else { continue }
      for radix: UInt32 in [2, 4, 8, 16, 32] {
        let shortest = shortestDigits(of: input, radix: radix)
        var sum = 0.0
        var position = shortest.pointPosition
        for digit in shortest.digits {
          position -= 1
          let bitsPerDigit = radix.trailingZeroBitCount
          sum += Double(sign: .plus, exponent: position * bitsPerDigit, significand: Double(digit))
        }
        #expect(sum == input, "\(input) in radix \(radix)")
        #expect(
          shortest.digits.first != 0 && shortest.digits.last != 0, "\(input) in radix \(radix)")
      }
    }
  }

  @Test func integersAgreeWithSwiftInEveryRadix() {
    var generator = SplitMix64(seed: 72)
    for _ in 0..<5_000 {
      let shift = UInt64.random(in: 11..<64, using: &generator)
      let integer = Int64(generator.next() >> shift) * (Bool.random(using: &generator) ? 1 : -1)
      for radix in 2...36 {
        #expect(
          numberToString(Double(integer), radix: radix) == String(integer, radix: radix),
          "\(integer) in radix \(radix)")
      }
    }
  }

  /// Integers below 2^53 take a shortcut in `numberToString`. The digit
  /// generation it bypasses must agree with it.
  @Test func generatedDigitsOfIntegersAgreeWithSwiftInEveryRadix() {
    var generator = SplitMix64(seed: 75)
    for _ in 0..<300 {
      let shift = UInt64.random(in: 11..<64, using: &generator)
      let integer = generator.next() >> shift
      guard integer != 0 else { continue }
      for radix: UInt32 in 2...36 {
        let shortest = shortestDigits(of: Double(integer), radix: radix)
        let characters = shortest.digits.map { digitCharacter($0) }
        let text = positionalNotation(digits: characters, pointPosition: shortest.pointPosition)
        #expect(text == String(integer, radix: Int(radix)), "\(integer) in radix \(radix)")
      }
    }
  }

  /// Integers beyond 2^53 are written with their shortest digits and padded
  /// with zeros, so they are not always the exact integer, but `parseInt`,
  /// which is exact, must read them back as the same Number.
  @Test func largeIntegersRoundTripThroughParseInt() {
    var generator = SplitMix64(seed: 73)
    for _ in 0..<300 {
      let exponent = Int.random(in: 53...1023, using: &generator)
      let significand = Double.random(in: 1..<2, using: &generator)
      let input = Double(sign: .plus, exponent: exponent, significand: significand)
      // Radix 10 switches to exponential notation, which parseInt does not read.
      for radix in 2...36 where radix != 10 {
        let text = numberToString(input, radix: radix)
        #expect(parseInt(text.utf16, radix: Int32(radix)) == input, "\(input) in radix \(radix)")
      }
    }
  }

  @Test func digitsIdentifyTheNumberAndNoShorterDigitsDo() {
    var generator = SplitMix64(seed: 74)
    for _ in 0..<150 {
      let input = abs(generator.nextDoubleWithRandomBits())
      guard input.isFinite, input != 0 else { continue }
      for radix: UInt32 in 2...36 {
        let shortest = shortestDigits(of: input, radix: radix)
        let radixExponent = shortest.pointPosition - shortest.digits.count
        let comment: Comment = "\(input) in radix \(radix)"
        #expect(shortest.digits.first != 0 && shortest.digits.last != 0, comment)
        #expect(shortest.digits.allSatisfy { $0 < radix }, comment)
        #expect(
          RoundingInterval(of: input).contains(
            shortest.digits, radix: radix, radixExponent: radixExponent), comment)

        // One digit fewer leaves two candidates: the digits cut short, and
        // the digits cut short with the last place raised by one.
        let cutShort = Array(shortest.digits.dropLast())
        for candidate in [cutShort, incremented(cutShort, radix: radix)]
        where candidate.contains(where: { $0 != 0 }) {
          let identifies = RoundingInterval(of: input)
            .contains(candidate, radix: radix, radixExponent: radixExponent + 1)
          #expect(!identifies, comment)
        }
      }
    }
  }

  @Test func snapToIntegerTruncatesOrRejectsFractions() {
    #expect(snapToInteger(16, .truncate, minimum: 2, maximum: 36) == 16)
    #expect(snapToInteger(16.9, .truncate, minimum: 2, maximum: 36) == 16)
    #expect(snapToInteger(2, .truncate, minimum: 2, maximum: 36) == 2)
    #expect(snapToInteger(36.5, .truncate, minimum: 2, maximum: 36) == 36)
    #expect(snapToInteger(-0.5, .truncate, minimum: 0, maximum: 1) == 0)
    #expect(snapToInteger(16, .reject, minimum: 2, maximum: 36) == 16)
    #expect(snapToInteger(16.5, .reject, minimum: 2, maximum: 36) == nil)
  }

  @Test func snapToIntegerRejectsWhatIsOutOfRange() {
    #expect(snapToInteger(1.9, .truncate, minimum: 2, maximum: 36) == nil)
    #expect(snapToInteger(37, .truncate, minimum: 2, maximum: 36) == nil)
    #expect(snapToInteger(.nan, .truncate, minimum: 2, maximum: 36) == nil)
    #expect(snapToInteger(.infinity, .truncate, minimum: 2, maximum: 36) == nil)
    #expect(snapToInteger(-.infinity, .truncate, minimum: .min, maximum: .max) == nil)
    #expect(snapToInteger(1e300, .truncate, minimum: .min, maximum: .max) == nil)
  }

  /// The digits of the integer one greater than the one given, in `radix`.
  private func incremented(_ digits: [UInt8], radix: UInt32) -> [UInt8] {
    var result = digits
    for index in result.indices.reversed() {
      if UInt32(result[index]) < radix - 1 {
        result[index] += 1
        return result
      }
      result[index] = 0
    }
    return [1] + result
  }
}

/// The values that round to a given positive Number: from halfway to the
/// Number below it to halfway to the Number above, the ends included when its
/// significand is even. Held as exact multiples of powers of two.
private struct RoundingInterval {
  private let lowerMultiple: UInt64
  private let lowerExponent: Int
  private let upperMultiple: UInt64
  private let upperExponent: Int
  private let endsAreIncluded: Bool

  init(of number: Double) {
    let (significand, exponent) = number.integerSignificandAndExponent
    // Just above a power of two, the Number below is half as far away.
    let lowerGapIsNarrower = significand == 1 << 52 && exponent > -1074
    lowerMultiple = lowerGapIsNarrower ? significand * 4 - 1 : significand * 2 - 1
    lowerExponent = lowerGapIsNarrower ? exponent - 2 : exponent - 1
    upperMultiple = significand * 2 + 1
    upperExponent = exponent - 1
    endsAreIncluded = significand.isMultiple(of: 2)
  }

  /// Whether `digits × radix^radixExponent` is in the interval, the digits
  /// being those of an integer written in `radix`.
  func contains(_ digits: [UInt8], radix: UInt32, radixExponent: Int) -> Bool {
    let aboveLower = comparison(
      digits, radix, radixExponent, to: lowerMultiple, timesTwoToThe: lowerExponent)
    let belowUpper = -comparison(
      digits, radix, radixExponent, to: upperMultiple, timesTwoToThe: upperExponent)
    return endsAreIncluded ? aboveLower >= 0 && belowUpper >= 0 : aboveLower > 0 && belowUpper > 0
  }

  /// The sign of `digits × radix^radixExponent - multiple × 2^binaryExponent`,
  /// found by scaling both sides to integers.
  private func comparison(
    _ digits: [UInt8],
    _ radix: UInt32,
    _ radixExponent: Int,
    to multiple: UInt64,
    timesTwoToThe binaryExponent: Int
  ) -> Int {
    var left = BigNatural()
    for digit in digits {
      left.multiply(by: radix, adding: UInt32(digit))
    }
    var right = BigNatural(multiple)
    if radixExponent >= 0 {
      left.multiply(by: radix, toThePower: radixExponent)
    } else {
      right.multiply(by: radix, toThePower: -radixExponent)
    }
    if binaryExponent >= 0 {
      right.multiply(by: 2, toThePower: binaryExponent)
    } else {
      left.multiply(by: 2, toThePower: -binaryExponent)
    }
    if left == right { return 0 }
    return left < right ? -1 : 1
  }
}
