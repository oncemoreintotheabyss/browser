/// The ASCII code point classes of the Infra Standard that URL patterns use.
/// https://infra.spec.whatwg.org/#code-points
extension Unicode.Scalar {
  var isASCIIAlpha: Bool {
    ("a"..."z").contains(self) || ("A"..."Z").contains(self)
  }

  var isASCIIDigit: Bool {
    ("0"..."9").contains(self)
  }

  var isASCIIHexDigit: Bool {
    isASCIIDigit || ("a"..."f").contains(self) || ("A"..."F").contains(self)
  }

  /// The ASCII lowercase form of this scalar; other scalars are unchanged.
  var asciiLowercased: Unicode.Scalar {
    ("A"..."Z").contains(self) ? Unicode.Scalar(UInt8(value) + 0x20) : self
  }
}
