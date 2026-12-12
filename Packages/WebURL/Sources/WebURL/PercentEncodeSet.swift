/// A percent-encode set: the code points that percent-encoding replaces with
/// `%XX` sequences.
/// https://url.spec.whatwg.org/#percent-encode-set
///
/// Every set contains the C0 controls and every code point above U+007E (~),
/// so membership only has to be decided per UTF-8 byte.
enum PercentEncodeSet: Sendable {
  case c0Control
  case component
  case fragment
  case path
  case query
  case specialQuery
  case userinfo

  /// Whether the code point whose value is `byte` is in this set. Bytes above
  /// 0x7E stand for non-ASCII code points, which are in every set.
  func contains(_ byte: UInt8) -> Bool {
    switch self {
    case .c0Control:
      return byte < 0x20 || byte > 0x7E
    case .component:
      // U+0024 ($) to U+0026 (&), U+002B (+), and U+002C (,).
      return PercentEncodeSet.userinfo.contains(byte) || (0x24...0x26).contains(byte)
        || byte == 0x2B || byte == 0x2C
    case .fragment:
      // U+0020 SPACE, U+0022 ("), U+003C (<), U+003E (>), and U+0060 (`).
      return PercentEncodeSet.c0Control.contains(byte) || byte == 0x20 || byte == 0x22
        || byte == 0x3C || byte == 0x3E || byte == 0x60
    case .path:
      // U+003F (?), U+005E (^), U+0060 (`), U+007B ({), and U+007D (}).
      return PercentEncodeSet.query.contains(byte) || byte == 0x3F || byte == 0x5E
        || byte == 0x60 || byte == 0x7B || byte == 0x7D
    case .query:
      // U+0020 SPACE, U+0022 ("), U+0023 (#), U+003C (<), and U+003E (>).
      return PercentEncodeSet.c0Control.contains(byte) || byte == 0x20 || byte == 0x22
        || byte == 0x23 || byte == 0x3C || byte == 0x3E
    case .specialQuery:
      // U+0027 (').
      return PercentEncodeSet.query.contains(byte) || byte == 0x27
    case .userinfo:
      // U+002F (/), U+003A (:), U+003B (;), U+003D (=), U+0040 (@),
      // U+005B ([) to U+005D (]), and U+007C (|).
      return PercentEncodeSet.path.contains(byte) || byte == 0x2F || byte == 0x3A
        || byte == 0x3B || byte == 0x3D || byte == 0x40 || (0x5B...0x5D).contains(byte)
        || byte == 0x7C
    }
  }

  /// UTF-8 percent-encodes `input` using this set.
  /// https://url.spec.whatwg.org/#string-utf-8-percent-encode
  func percentEncode(_ input: some StringProtocol) -> String {
    var output = ""
    for byte in input.utf8 {
      appendPercentEncoded(byte, to: &output)
    }
    return output
  }

  /// Percent-encodes `input` after encoding it in `encoding`, or in UTF-8
  /// when there is none. A scalar value the encoding lacks becomes a
  /// percent-encoded decimal character reference, "%26%238722%3B".
  /// https://url.spec.whatwg.org/#string-percent-encode-after-encoding
  func percentEncode(_ input: String, encoding: (any WebURL.QueryEncoding)?) -> String {
    guard let encoding else { return percentEncode(input) }
    var output = ""
    for run in encoding.encodeOrFail(input) {
      for byte in run.bytes {
        appendPercentEncoded(byte, to: &output)
      }
      if let unencodable = run.unencodable {
        output += "%26%23\(unencodable.value)%3B"
      }
    }
    return output
  }

  /// UTF-8 percent-encodes one scalar value using this set.
  /// https://url.spec.whatwg.org/#utf-8-percent-encode
  func percentEncode(_ scalar: Unicode.Scalar) -> String {
    percentEncode(String(scalar))
  }

  private func appendPercentEncoded(_ byte: UInt8, to output: inout String) {
    guard contains(byte) else {
      output.unicodeScalars.append(Unicode.Scalar(byte))
      return
    }
    output.append("%")
    output.unicodeScalars.append(PercentEncodeSet.upperHexDigit(byte >> 4))
    output.unicodeScalars.append(PercentEncodeSet.upperHexDigit(byte & 0x0F))
  }

  private static func upperHexDigit(_ value: UInt8) -> Unicode.Scalar {
    Unicode.Scalar(value < 10 ? 0x30 + value : 0x41 + value - 10)
  }
}
