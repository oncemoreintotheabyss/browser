extension Double {
  /// A positive finite Double as `significand × 2^exponent`, with an integer
  /// significand below 2^53. For normal numbers the significand has its 53rd
  /// bit set; for subnormal ones the exponent is the smallest there is.
  var integerSignificandAndExponent: (significand: UInt64, exponent: Int) {
    precondition(isFinite && self > 0, "Only positive finite numbers are decomposed")
    if isNormal {
      return (significandBitPattern | 1 << 52, Int(exponent) - 52)
    }
    return (significandBitPattern, -1074)
  }
}
