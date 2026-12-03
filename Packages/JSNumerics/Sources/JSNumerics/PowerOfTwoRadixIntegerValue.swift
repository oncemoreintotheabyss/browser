/// The Number value of an integer written with any number of digits in radix
/// 2, 4, 8, 16 or 32: the mathematical value rounded once to the nearest
/// Double, a tie going to the even significand, and to infinity when it is
/// out of range.
///
/// `digits` are digit values, most significant first, each below
/// `2^bitsPerDigit`. The same holds for any power-of-two radix up to 2^32,
/// which is how a `BigNatural` is rounded.
///
/// This is 𝔽(MV) for a NonDecimalIntegerLiteral.
/// ECMA-262 section 12.9.3: <https://tc39.es/ecma262/#sec-literals-numeric-literals>
func powerOfTwoRadixIntegerValue(digits: some Sequence<UInt32>, bitsPerDigit: Int) -> Double {
  // The first 64 significant bits are kept exactly. Of the bits after them
  // only two things matter to rounding: how many there are, and whether any
  // is set.
  var leadingBits: UInt64 = 0
  var droppedBitCount = 0
  var droppedBitsAreNonzero = false

  for digit in digits {
    for bitIndex in (0..<bitsPerDigit).reversed() {
      let bit = UInt64(digit >> UInt32(bitIndex)) & 1
      if leadingBits >> 63 == 0 {
        leadingBits = leadingBits << 1 | bit
      } else {
        droppedBitCount += 1
        if bit == 1 { droppedBitsAreNonzero = true }
      }
    }
  }

  // A Double keeps 53 of the 64 bits. Folding the dropped bits into the
  // lowest kept bit leaves which way the 64 bits round unchanged, except for
  // turning a false tie into "above half", which is what it should be.
  if droppedBitsAreNonzero { leadingBits |= 1 }
  let rounded = Double(leadingBits)
  return Double(sign: .plus, exponent: droppedBitCount, significand: rounded)
}
