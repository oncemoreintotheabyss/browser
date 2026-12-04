/// Converts between bytes and the strings this package's API uses for them,
/// whose code points are the bytes (U+0000 to U+00FF), as Fetch's isomorphic
/// decode and encode do. https://infra.spec.whatwg.org/#isomorphic-decode
enum IsomorphicString {
  /// The bytes `string` stands for, or nil when it holds a code point above
  /// U+00FF and so is not the isomorphic decoding of any bytes.
  static func bytes(_ string: String) -> [UInt8]? {
    var bytes: [UInt8] = []
    bytes.reserveCapacity(string.unicodeScalars.count)
    for scalar in string.unicodeScalars {
      guard scalar.value <= 0xFF else { return nil }
      bytes.append(UInt8(scalar.value))
    }
    return bytes
  }

  /// The string whose code points are `bytes`.
  static func string(_ bytes: some Sequence<UInt8>) -> String {
    String(String.UnicodeScalarView(bytes.map { Unicode.Scalar($0) }))
  }
}
