import Testing

@testable import JSNumerics

@Suite struct BigIntegerArithmeticTests {
  /// Small operands, whose results `Int` computes exactly.
  static func smallPairs() -> [(Int, Int)] {
    var generator = SplitMix64(seed: 341)
    var pairs: [(Int, Int)] = [(0, 0), (0, 5), (-5, 0), (1, -1), (-7, 3), (7, -3), (-7, -3)]
    for _ in 0..<2000 {
      let width = Int.random(in: 1...31, using: &generator)
      let left = Int.random(in: -(1 << width)...(1 << width), using: &generator)
      let right = Int.random(in: -(1 << width)...(1 << width), using: &generator)
      pairs.append((left, right))
    }
    return pairs
  }

  @Test func agreesWithIntOnSmallValues() {
    for (left, right) in Self.smallPairs() {
      let comment: Comment = "\(left), \(right)"
      let bigLeft = BigInteger(left)
      let bigRight = BigInteger(right)
      #expect(bigLeft + bigRight == BigInteger(left + right), comment)
      #expect(bigLeft - bigRight == BigInteger(left - right), comment)
      #expect(-bigLeft == BigInteger(-left), comment)
      #expect(bigLeft.multiplied(by: bigRight) == BigInteger(left * right), comment)
      #expect((bigLeft < bigRight) == (left < right), comment)
      if right != 0 {
        let (quotient, remainder) = bigLeft.quotientAndRemainder(dividingBy: bigRight)
        #expect(quotient == BigInteger(left / right), comment)
        #expect(remainder == BigInteger(left % right), comment)
      }
    }
  }

  @Test func divisionOfLargeValuesInvertsMultiplication() {
    var generator = SplitMix64(seed: 262)
    for _ in 0..<300 {
      let dividend = randomBigInteger(
        limbCount: Int.random(in: 1...12, using: &generator), using: &generator)
      let divisor = randomBigInteger(
        limbCount: Int.random(in: 1...8, using: &generator), using: &generator)
      guard !divisor.isZero else { continue }
      let (quotient, remainder) = dividend.quotientAndRemainder(dividingBy: divisor)
      let comment: Comment = "\(bigIntToString(dividend)) / \(bigIntToString(divisor))"
      #expect(quotient.multiplied(by: divisor).map { $0 + remainder } == dividend, comment)
      #expect(remainder.magnitude < divisor.magnitude, comment)
      #expect(remainder.isZero || remainder.isNegative == dividend.isNegative, comment)
    }
  }

  @Test func divisionNeedingTheEstimateCorrected() {
    // 2^128 - 1 divided by 2^64 + 1, and a divisor whose top limb is all ones.
    let dividend = BigInteger(
      isNegative: false, magnitude: BigNatural.powerOfTwo(128) - BigNatural(1))
    let divisor = BigInteger(
      isNegative: false, magnitude: BigNatural.powerOfTwo(64) + BigNatural(1))
    let (quotient, remainder) = dividend.quotientAndRemainder(dividingBy: divisor)
    #expect(bigIntToString(quotient) == "18446744073709551615")
    #expect(remainder.isZero)

    let topHeavy = BigInteger(
      isNegative: false, magnitude: BigNatural(limbs: [0, 0xFFFF_FFFF, 0xFFFF_FFFF]))
    let topDivisor = BigInteger(isNegative: false, magnitude: BigNatural(limbs: [1, 0xFFFF_FFFF]))
    let (topQuotient, topRemainder) = topHeavy.quotientAndRemainder(dividingBy: topDivisor)
    #expect(topQuotient.multiplied(by: topDivisor).map { $0 + topRemainder } == topHeavy)
    #expect(topRemainder.magnitude < topDivisor.magnitude)
  }

  @Test func exponentiation() {
    #expect(
      BigInteger(2).raised(to: BigInteger(100)).map { bigIntToString($0) }
        == "1267650600228229401496703205376")
    #expect(BigInteger(-3).raised(to: BigInteger(3)) == BigInteger(-27))
    #expect(BigInteger(-3).raised(to: BigInteger(4)) == BigInteger(81))
    #expect(BigInteger(0).raised(to: BigInteger(0)) == BigInteger(1))
    #expect(BigInteger(-1).raised(to: BigInteger(Int.max)) == BigInteger(-1))
    #expect(BigInteger(1).raised(to: BigInteger(Int.max)) == BigInteger(1))
    #expect(BigInteger(0).raised(to: BigInteger(Int.max)) == BigInteger(0))
    #expect(BigInteger(2).raised(to: BigInteger(-1)) == nil)
    #expect(BigInteger(2).raised(to: BigInteger(BigInteger.maximumBitWidth)) == nil)
    #expect(BigInteger(2).raised(to: BigInteger(BigInteger.maximumBitWidth - 1)) != nil)
    #expect(BigInteger(-2).raised(to: BigInteger(3)) == BigInteger(-8))
    #expect(BigInteger(3).raised(to: BigInteger(BigInteger.maximumBitWidth)) == nil)
  }

  @Test func exponentiationAgreesWithRepeatedMultiplication() {
    for base in [3, -7, 10, 12345] {
      var product = BigInteger(1)
      for exponent in 0..<40 {
        #expect(
          BigInteger(base).raised(to: BigInteger(exponent)) == product, "\(base) ** \(exponent)")
        product = product.multiplied(by: BigInteger(base)) ?? .zero
      }
    }
  }

  @Test func multiplicationPastTheLimitIsNil() {
    let wide = BigInteger(1).shiftedLeft(by: BigInteger(BigInteger.maximumBitWidth / 2))
    #expect(wide.flatMap { $0.multiplied(by: $0) } == nil)
  }

  @Test func zeroIsNeverNegative() {
    let zero = BigInteger(5) - BigInteger(5)
    #expect(!zero.isNegative)
    #expect(-zero == BigInteger.zero)
    #expect(BigInteger(-5).multiplied(by: .zero) == .zero)
  }
}

/// A BigInteger with random limbs and a random sign.
func randomBigInteger(limbCount: Int, using generator: inout SplitMix64) -> BigInteger {
  let limbs = (0..<limbCount).map { _ in UInt32(truncatingIfNeeded: generator.next()) }
  return BigInteger(isNegative: generator.next() & 1 == 1, magnitude: BigNatural(limbs: limbs))
}
