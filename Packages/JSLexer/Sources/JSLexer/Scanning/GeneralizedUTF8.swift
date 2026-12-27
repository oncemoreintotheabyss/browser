/// Generalized UTF-8 (WTF-8): UTF-8 extended to encode a lone surrogate as the three bytes UTF-8's
/// pattern gives its code point. A surrogate pair is encoded as the one code point it stands for,
/// so text without lone surrogates is ordinary UTF-8.
///
/// WTF-8: <https://simonsapin.github.io/wtf-8/>
enum GeneralizedUTF8 {
  /// The bytes of `codeUnits`.
  static func encode(_ codeUnits: some Collection<UInt16>) -> [UInt8] {
    var bytes: [UInt8] = []
    bytes.reserveCapacity(codeUnits.count)
    var pendingLead: UInt32?
    for codeUnit in codeUnits {
      let value = UInt32(codeUnit)
      if let lead = pendingLead {
        pendingLead = nil
        if (0xDC00...0xDFFF).contains(value) {
          append(0x10000 + ((lead - 0xD800) << 10) + (value - 0xDC00), to: &bytes)
          continue
        }
        append(lead, to: &bytes)
      }
      if (0xD800...0xDBFF).contains(value) {
        pendingLead = value
      } else {
        append(value, to: &bytes)
      }
    }
    if let lead = pendingLead { append(lead, to: &bytes) }
    return bytes
  }

  /// Appends the bytes of one code point, which may be a surrogate.
  private static func append(_ codePoint: UInt32, to bytes: inout [UInt8]) {
    switch codePoint {
    case ..<0x80:
      bytes.append(UInt8(codePoint))
    case ..<0x800:
      bytes.append(UInt8(0xC0 | codePoint >> 6))
      bytes.append(continuation(codePoint))
    case ..<0x10000:
      bytes.append(UInt8(0xE0 | codePoint >> 12))
      bytes.append(continuation(codePoint >> 6))
      bytes.append(continuation(codePoint))
    default:
      bytes.append(UInt8(0xF0 | codePoint >> 18))
      bytes.append(continuation(codePoint >> 12))
      bytes.append(continuation(codePoint >> 6))
      bytes.append(continuation(codePoint))
    }
  }

  private static func continuation(_ bits: UInt32) -> UInt8 {
    UInt8(0x80 | bits & 0x3F)
  }
}
