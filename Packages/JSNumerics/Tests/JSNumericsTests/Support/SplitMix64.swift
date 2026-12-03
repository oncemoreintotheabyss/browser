/// A small seeded generator, so that property tests try the same values on
/// every run and a failure can be reproduced.
struct SplitMix64: RandomNumberGenerator {
  private var state: UInt64

  init(seed: UInt64) {
    state = seed
  }

  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var mixed = state
    mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    return mixed ^ (mixed >> 31)
  }

  /// A Double with uniformly random bits: every exponent is equally likely,
  /// so subnormals, huge values, infinities and NaNs all turn up.
  mutating func nextDoubleWithRandomBits() -> Double {
    Double(bitPattern: next())
  }
}
