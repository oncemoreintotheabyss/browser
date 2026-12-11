/// One subtest of the legacy multi-byte encoding tests
/// (`encoding/legacy-mb-*/*/*-encode-{form,href}*.html`), read from its name.
///
/// Upstream names each subtest after the code point it encodes and what its
/// reference encoder expects in the URL: "cjk U+4E00 一 %B0%EC" for a form,
/// " U+20AC € %26%238364%3B" for an error, which the browser writes as a
/// character reference. The upstream test compares the two percent-decoded,
/// and so does this.
struct WPTEncodeSubtest {
  let name: String
  let scalar: Unicode.Scalar
  /// The bytes the encoder should produce, percent-decoded.
  let expected: [UInt8]

  /// Returns `nil` for a name that is not in the shape above.
  init?(name: String) {
    let words = name.unicodeScalars.split(separator: " ")
    guard let codePoint = words.first(where: { $0.starts(with: "U+".unicodeScalars) }),
      let value = UInt32(String(String.UnicodeScalarView(codePoint.dropFirst(2))), radix: 16),
      let scalar = Unicode.Scalar(value),
      let expected = words.last.flatMap(Self.percentDecoded)
    else { return nil }
    self.name = name
    self.scalar = scalar
    self.expected = expected
  }

  /// "%B0%A1" to [0xB0, 0xA1], and "%26%23128%3B" to the bytes of "&#128;".
  private static func percentDecoded(_ text: some Collection<Unicode.Scalar>) -> [UInt8]? {
    var bytes: [UInt8] = []
    var rest = text[...]
    while let first = rest.first {
      guard first.isASCII else { return nil }
      guard first == "%" else {
        bytes.append(UInt8(first.value))
        rest = rest.dropFirst()
        continue
      }
      let digits = String(String.UnicodeScalarView(rest.dropFirst().prefix(2)))
      guard digits.count == 2, let byte = UInt8(digits, radix: 16) else { return nil }
      bytes.append(byte)
      rest = rest.dropFirst(3)
    }
    return bytes
  }
}
