/// The Number value of an integer written with any number of digits in a
/// radix from 2 to 36: the mathematical value rounded once to the nearest
/// Double, a tie going to the even significand, and to infinity when it is
/// out of range.
///
/// `digits` are digit values, most significant first, each below `radix`.
///
/// parseInt lets an implementation approximate here, by ignoring decimal
/// digits after the 20th and by any means for radixes that are not a power of
/// two. This does neither: the result is exact in every radix.
///
/// ECMA-262 section 19.2.5, step 14: <https://tc39.es/ecma262/#sec-parseint-string-radix>
func radixIntegerValue(digits: [UInt32], radix: UInt32) -> Double {
  if radix.nonzeroBitCount == 1 {
    return powerOfTwoRadixIntegerValue(digits: digits, bitsPerDigit: radix.trailingZeroBitCount)
  }

  // Every finite Double is below 2^1024, and more digits only make the value
  // larger, so the exact integer never needs more than a few limbs beyond that.
  let bitWidthOfInfinity = 1025
  var value = BigNatural()
  // Digits are gathered into a chunk that fits a limb, so the big number is
  // touched once per chunk rather than once per digit.
  var chunk: UInt32 = 0
  var chunkScale: UInt32 = 1
  for digit in digits {
    chunk = chunk * radix + digit
    chunkScale *= radix
    if chunkScale > UInt32.max / radix {
      value.multiply(by: chunkScale, adding: chunk)
      chunk = 0
      chunkScale = 1
      if value.bitWidth >= bitWidthOfInfinity { return .infinity }
    }
  }
  if chunkScale > 1 { value.multiply(by: chunkScale, adding: chunk) }
  return value.roundedToDouble()
}
