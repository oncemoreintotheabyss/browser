import Testing

@testable import JSNumerics

@Suite struct NumberToStringTests {
  struct Case: Decodable {
    let file: String?
    let number: String
    let expected: String
  }

  @Test(arguments: ["test262/number-to-string.json", "number-to-string.json"])
  func fixture(path: String) throws {
    let fixture = try Fixture<Case>(path)
    #expect(!fixture.cases.isEmpty)
    for testCase in fixture.cases {
      let input = try number(testCase.number)
      #expect(
        numberToString(input) == testCase.expected,
        "\(testCase.number) from \(testCase.file ?? path)")
    }
  }

  /// Swift reads everything Number::toString writes, so its correctly rounded
  /// parser can check that the digits identify the value.
  @Test func roundTripsThroughSwiftParser() {
    var generator = SplitMix64(seed: 20)
    for _ in 0..<200_000 {
      let input = generator.nextDoubleWithRandomBits()
      guard input.isFinite else { continue }
      let text = numberToString(input)
      #expect(Double(text) == input, "\(text)")
    }
  }

  @Test func digitsAreTheShortestThatRoundTrip() {
    var generator = SplitMix64(seed: 21)
    for _ in 0..<100_000 {
      let input = abs(generator.nextDoubleWithRandomBits())
      guard input.isFinite, input != 0 else { continue }
      let shortest = shortestDecimalDigits(of: input)
      #expect(shortest.digits.first != 0 && shortest.digits.last != 0, "\(input)")
      guard shortest.digits.count > 1 else { continue }
      // One digit fewer leaves two candidates: the digits cut short, and the
      // digits cut short with the last place raised by one.
      let cutShort = Array(shortest.digits.dropLast())
      let exponent = shortest.pointPosition - cutShort.count
      for candidate in [cutShort, incremented(cutShort)] {
        let text = candidate.map(String.init).joined() + "e\(exponent)"
        #expect(Double(text) != input, "\(text) is shorter than the digits of \(input)")
      }
    }
  }

  /// The decimal digits of the integer one greater than the one given.
  private func incremented(_ digits: [UInt8]) -> [UInt8] {
    var result = digits
    for index in result.indices.reversed() {
      if result[index] < 9 {
        result[index] += 1
        return result
      }
      result[index] = 0
    }
    return [1] + result
  }
}
