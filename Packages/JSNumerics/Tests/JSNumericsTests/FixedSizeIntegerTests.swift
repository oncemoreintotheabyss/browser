import Testing

@testable import JSNumerics

@Suite struct FixedSizeIntegerTests {
  struct ByteConversionCase: Decodable {
    let number: String
    let toInt8: Int8
    let toUint8: UInt8
    let toUint8Clamp: UInt8
    let toInt16: Int16
    let toUint16: UInt16
    let toInt32: Int32
    let toUint32: UInt32
  }

  struct OperationCase: Decodable {
    let file: String
    let operation: String
    let number: String
    let expected: Int64
  }

  @Test func byteConversionValues() throws {
    let fixture = try Fixture<ByteConversionCase>("test262/byte-conversion-values.json")
    #expect(!fixture.cases.isEmpty)
    for testCase in fixture.cases {
      let input = try number(testCase.number)
      let comment: Comment = "\(testCase.number)"
      #expect(toInt8(input) == testCase.toInt8, comment)
      #expect(toUInt8(input) == testCase.toUint8, comment)
      #expect(toUInt8Clamp(input) == testCase.toUint8Clamp, comment)
      #expect(toInt16(input) == testCase.toInt16, comment)
      #expect(toUInt16(input) == testCase.toUint16, comment)
      #expect(toInt32(input) == testCase.toInt32, comment)
      #expect(toUInt32(input) == testCase.toUint32, comment)
    }
  }

  @Test func typeConversionTests() throws {
    let fixture = try Fixture<OperationCase>("test262/fixed-size-integers.json")
    #expect(!fixture.cases.isEmpty)
    for testCase in fixture.cases {
      let input = try number(testCase.number)
      let comment: Comment = "\(testCase.operation)(\(testCase.number)) from \(testCase.file)"
      switch testCase.operation {
      case "toInt32": #expect(Int64(toInt32(input)) == testCase.expected, comment)
      case "toUint16": #expect(Int64(toUInt16(input)) == testCase.expected, comment)
      case "toUint32": #expect(Int64(toUInt32(input)) == testCase.expected, comment)
      default: Issue.record("Unknown operation \(testCase.operation)")
      }
    }
  }

  /// The low 32 bits of truncate(number), worked out from the bits of the
  /// Double with integer arithmetic only.
  private func lowBitsOfTruncation(_ number: Double) -> UInt32 {
    guard number.isFinite, number != 0 else { return 0 }
    let significand = number.significandBitPattern | (number.isNormal ? 1 << 52 : 0)
    let exponent = Int(number.exponent) - 52
    let magnitude: UInt64 =
      if exponent >= 32 {
        0
      } else if exponent >= 0 {
        significand << UInt64(exponent)
      } else if exponent > -64 {
        significand >> UInt64(-exponent)
      } else {
        0
      }
    let lowBits = UInt32(truncatingIfNeeded: magnitude)
    return number < 0 ? ~lowBits &+ 1 : lowBits
  }

  @Test func agreesWithIntegerArithmeticOnRandomDoubles() {
    var generator = SplitMix64(seed: 15)
    for _ in 0..<200_000 {
      let input = generator.nextDoubleWithRandomBits()
      let lowBits = lowBitsOfTruncation(input)
      let comment: Comment = "\(input)"
      #expect(toUInt32(input) == lowBits, comment)
      #expect(toInt32(input) == Int32(bitPattern: lowBits), comment)
      #expect(toUInt16(input) == UInt16(truncatingIfNeeded: lowBits), comment)
      #expect(toInt16(input) == Int16(truncatingIfNeeded: lowBits), comment)
      #expect(toUInt8(input) == UInt8(truncatingIfNeeded: lowBits), comment)
      #expect(toInt8(input) == Int8(truncatingIfNeeded: lowBits), comment)
    }
  }

  @Test func isIdempotent() {
    var generator = SplitMix64(seed: 16)
    for _ in 0..<10_000 {
      let input = generator.nextDoubleWithRandomBits()
      #expect(toInt32(Double(toInt32(input))) == toInt32(input))
      #expect(toInt32(Double(toUInt32(input))) == toInt32(input))
      #expect(toUInt32(Double(toInt32(input))) == toUInt32(input))
    }
  }
}
