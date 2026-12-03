import Testing

@testable import JSNumerics

@Suite struct IntegerConversionTests {
  @Test func toIntegerOrInfinityTruncatesTowardZero() {
    #expect(toIntegerOrInfinity(1.9) == 1)
    #expect(toIntegerOrInfinity(-1.9) == -1)
    #expect(toIntegerOrInfinity(4_294_967_296.5) == 4_294_967_296)
    #expect(toIntegerOrInfinity(1e300) == 1e300)
    #expect(toIntegerOrInfinity(.infinity) == .infinity)
    #expect(toIntegerOrInfinity(-.infinity) == -.infinity)
  }

  @Test func toIntegerOrInfinityNeverReturnsNegativeZero() {
    for input in [Double.nan, 0, -0.0, -0.5, -5e-324, 0.5] {
      let result = toIntegerOrInfinity(input)
      #expect(result == 0 && result.sign == .plus, "\(input)")
    }
  }

  @Test func toUInt8ClampRoundsHalfToEven() {
    #expect(toUInt8Clamp(0.5) == 0)
    #expect(toUInt8Clamp(1.5) == 2)
    #expect(toUInt8Clamp(2.5) == 2)
    #expect(toUInt8Clamp(2.5000000000000004) == 3)
    #expect(toUInt8Clamp(253.5) == 254)
    #expect(toUInt8Clamp(254.5) == 254)
    #expect(toUInt8Clamp(254.50000000000003) == 255)
  }

  @Test func toUInt8ClampSaturates() {
    #expect(toUInt8Clamp(-.infinity) == 0)
    #expect(toUInt8Clamp(-1) == 0)
    #expect(toUInt8Clamp(-0.0) == 0)
    #expect(toUInt8Clamp(.nan) == 0)
    #expect(toUInt8Clamp(255.5) == 255)
    #expect(toUInt8Clamp(256) == 255)
    #expect(toUInt8Clamp(.infinity) == 255)
  }

  @Test func toLengthClampsToSafeIntegers() {
    #expect(maximumSafeInteger == 1 << 53 - 1)
    #expect(toLength(.nan) == 0)
    #expect(toLength(-.infinity) == 0)
    #expect(toLength(-1) == 0)
    #expect(toLength(-0.0) == 0)
    #expect(toLength(0.9) == 0)
    #expect(toLength(1.9) == 1)
    #expect(toLength(4_294_967_296) == 4_294_967_296)
    #expect(toLength(9_007_199_254_740_991) == maximumSafeInteger)
    #expect(toLength(9_007_199_254_740_992) == maximumSafeInteger)
    #expect(toLength(.infinity) == maximumSafeInteger)
  }

  @Test func toIndexAcceptsIntegerIndices() {
    #expect(toIndex(.nan) == 0)
    #expect(toIndex(-0.0) == 0)
    #expect(toIndex(-0.9) == 0)
    #expect(toIndex(0.9) == 0)
    #expect(toIndex(42.5) == 42)
    #expect(toIndex(9_007_199_254_740_991) == maximumSafeInteger)
  }

  @Test func toIndexRejectsWhatIsOutOfRange() {
    #expect(toIndex(-1) == nil)
    #expect(toIndex(-.infinity) == nil)
    #expect(toIndex(9_007_199_254_740_992) == nil)
    #expect(toIndex(.infinity) == nil)
  }
}
