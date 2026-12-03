extension String {
  /// This string in ASCII lowercase: only A to Z change.
  ///
  /// `lowercased()` is wrong for names in the DOM: it also changes letters
  /// outside ASCII, such as the Kelvin sign.
  func asciiLowercased() -> String {
    guard utf8.contains(where: { $0 >= 0x41 && $0 <= 0x5A }) else { return self }
    var result = String.UnicodeScalarView()
    for scalar in unicodeScalars {
      let isUppercase = scalar >= "A" && scalar <= "Z"
      result.append(isUppercase ? Unicode.Scalar(UInt8(scalar.value) + 0x20) : scalar)
    }
    return String(result)
  }

  /// This string in ASCII uppercase: only a to z change.
  func asciiUppercased() -> String {
    guard utf8.contains(where: { $0 >= 0x61 && $0 <= 0x7A }) else { return self }
    var result = String.UnicodeScalarView()
    for scalar in unicodeScalars {
      let isLowercase = scalar >= "a" && scalar <= "z"
      result.append(isLowercase ? Unicode.Scalar(UInt8(scalar.value) - 0x20) : scalar)
    }
    return String(result)
  }
}
