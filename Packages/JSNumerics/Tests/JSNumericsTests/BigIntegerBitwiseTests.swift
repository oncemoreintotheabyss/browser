import Testing

@testable import JSNumerics

@Suite struct BigIntegerBitwiseTests {
  @Test func agreesWithIntOnSmallValues() {
    for (left, right) in BigIntegerArithmeticTests.smallPairs() {
      let comment: Comment = "\(left), \(right)"
      let bigLeft = BigInteger(left)
      let bigRight = BigInteger(right)
      #expect(bigLeft & bigRight == BigInteger(left & right), comment)
      #expect(bigLeft | bigRight == BigInteger(left | right), comment)
      #expect(bigLeft ^ bigRight == BigInteger(left ^ right), comment)
      #expect(~bigLeft == BigInteger(~left), comment)
      // Operands have at most 32 bits, so shifting by under 30 fits an Int.
      let count = right % 30
      let shifted = count >= 0 ? left << count : left >> -count
      #expect(bigLeft.shiftedLeft(by: BigInteger(count)) == BigInteger(shifted), comment)
      #expect(bigLeft.shiftedRight(by: BigInteger(-count)) == BigInteger(shifted), comment)
    }
  }

  @Test func rightShiftRoundsTowardNegativeInfinity() {
    #expect(BigInteger(-1).shiftedRight(by: BigInteger(1000)) == BigInteger(-1))
    #expect(BigInteger(-5).shiftedRight(by: BigInteger(1)) == BigInteger(-3))
    #expect(BigInteger(5).shiftedRight(by: BigInteger(Int.max)) == .zero)
    let huge = BigInteger(1).shiftedLeft(by: BigInteger(100)).map { -$0 }
    #expect(huge.flatMap { $0.shiftedRight(by: BigInteger(99)) } == BigInteger(-2))
  }

  @Test func leftShiftPastTheLimitIsNil() {
    #expect(BigInteger(1).shiftedLeft(by: BigInteger(BigInteger.maximumBitWidth)) == nil)
    #expect(BigInteger(1).shiftedLeft(by: BigInteger(BigInteger.maximumBitWidth - 1)) != nil)
    #expect(BigInteger(0).shiftedLeft(by: BigInteger(Int.max)) == .zero)
  }

  @Test func wideOperands() {
    let allOnes = BigInteger(
      isNegative: false, magnitude: BigNatural.powerOfTwo(96) - BigNatural(1))
    #expect(allOnes & BigInteger(-1) == allOnes)
    #expect(allOnes ^ BigInteger(-1) == -allOnes - BigInteger(1))
    #expect(BigInteger(-1) | allOnes == BigInteger(-1))
    #expect(-allOnes & allOnes == BigInteger(1))
  }
}
