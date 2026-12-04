// ASCII case folding, as Selectors and HTML mean it: only A to Z change, and
// every other code point is left as it is.

extension String {
  /// This string with its ASCII uppercase letters made lowercase.
  @usableFromInline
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

extension UInt8 {
  /// This byte, made lowercase when it is an ASCII uppercase letter.
  @inlinable var asciiLowercased: UInt8 {
    self >= 0x41 && self <= 0x5A ? self + 0x20 : self
  }
}
