// ASCII case folding, as Selectors and HTML mean it: only A to Z change, and
// every other code point is left as it is.

extension String {
  /// Whether this string and `other` are the same code points: the
  /// "identical to" of the Infra Standard, which is how selectors compare
  /// names and values. Swift's `==` is not that: it calls strings equal
  /// that are canonically equivalent, such as U+00C4 and `A` followed by
  /// U+0308, or the Kelvin sign and `K`.
  @inlinable
  func isIdentical(to other: String) -> Bool {
    utf8.elementsEqual(other.utf8)
  }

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

  /// Whether this string and `other` are the same code points once ASCII
  /// uppercase letters are made lowercase.
  @usableFromInline
  func isEqualIgnoringASCIICase(to other: String) -> Bool {
    utf8.count == other.utf8.count
      && zip(utf8, other.utf8).allSatisfy { $0.asciiLowercased == $1.asciiLowercased }
  }
}

extension UInt8 {
  /// This byte, made lowercase when it is an ASCII uppercase letter.
  @inlinable var asciiLowercased: UInt8 {
    self >= 0x41 && self <= 0x5A ? self + 0x20 : self
  }
}
