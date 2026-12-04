extension String {
  /// This string with its ASCII uppercase letters made lowercase, and every
  /// other code point left as it is: how CSS compares keywords ("ASCII
  /// case-insensitive", CSS Values 4, section 2.6). Swift's `lowercased()`
  /// is not that: it makes the Kelvin sign a `k`, so `Khaki` written with
  /// one would be a named color.
  func asciiLowercased() -> String {
    guard utf8.contains(where: { $0 >= 0x41 && $0 <= 0x5A }) else { return self }
    var result = String.UnicodeScalarView()
    for scalar in unicodeScalars {
      let isUppercase = scalar >= "A" && scalar <= "Z"
      result.append(isUppercase ? Unicode.Scalar(UInt8(scalar.value) + 0x20) : scalar)
    }
    return String(result)
  }
}
