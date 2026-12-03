import ICU

/// The domain parser: turns a domain into its ASCII form with IDNA.
/// https://url.spec.whatwg.org/#concept-domain-to-ascii
///
/// Unicode ToASCII (UTS #46) comes from the system ICU.
struct DomainParser: Sendable {
  /// Parses a domain the way the host parser asks for it, which is with the
  /// standard's `beStrict` set to false. Returns nil on failure.
  func parse(_ domain: String) -> String? {
    let result: String
    if domain.utf8.allSatisfy({ $0 < 0x80 }) {
      // An ASCII domain is lowercased and otherwise left alone, whatever
      // Unicode ToASCII would say about it, for web compatibility.
      result = domain.lowercased()
    } else {
      guard let ascii = unicodeToASCII(domain) else { return nil }
      result = ascii
    }

    guard !result.isEmpty else { return nil }
    guard !result.unicodeScalars.contains(where: isForbiddenDomainCodePoint) else { return nil }
    return result
  }

  /// https://url.spec.whatwg.org/#forbidden-domain-code-point
  private func isForbiddenDomainCodePoint(_ scalar: Unicode.Scalar) -> Bool {
    scalar.isForbiddenHostCodePoint || scalar.value <= 0x1F || scalar == "%" || scalar.value == 0x7F
  }

  /// The errors Unicode ToASCII records that the standard switches off:
  /// CheckHyphens is false and VerifyDnsLength is false.
  private var ignoredErrors: UInt32 {
    UInt32(UIDNA_ERROR_EMPTY_LABEL) | UInt32(UIDNA_ERROR_LABEL_TOO_LONG)
      | UInt32(UIDNA_ERROR_DOMAIN_NAME_TOO_LONG) | UInt32(UIDNA_ERROR_LEADING_HYPHEN)
      | UInt32(UIDNA_ERROR_TRAILING_HYPHEN) | UInt32(UIDNA_ERROR_HYPHEN_3_4)
  }

  /// Unicode ToASCII with CheckBidi and CheckJoiners on, UseSTD3ASCIIRules
  /// off, and nontransitional processing.
  /// https://url.spec.whatwg.org/#concept-domain-to-ascii
  private func unicodeToASCII(_ domain: String) -> String? {
    let options =
      UInt32(UIDNA_CHECK_BIDI) | UInt32(UIDNA_CHECK_CONTEXTJ)
      | UInt32(UIDNA_NONTRANSITIONAL_TO_ASCII) | UInt32(UIDNA_NONTRANSITIONAL_TO_UNICODE)
    var openStatus = U_ZERO_ERROR
    let idna = uidna_openUTS46(options, &openStatus)
    guard openStatus.rawValue <= U_ZERO_ERROR.rawValue, let idna else { return nil }
    defer { uidna_close(idna) }

    let source = Array(domain.utf16)
    // ASCII output is at most a small multiple of the input; ICU reports the
    // length it needs when the first buffer is too small.
    var destination = [UInt16](repeating: 0, count: max(256, source.count * 4))
    for _ in 0..<2 {
      var info = UIDNAInfo()
      info.size = Int16(MemoryLayout<UIDNAInfo>.size)
      var status = U_ZERO_ERROR
      let length = uidna_nameToASCII(
        idna,
        source,
        Int32(source.count),
        &destination,
        Int32(destination.count),
        &info,
        &status
      )
      if status == U_BUFFER_OVERFLOW_ERROR {
        destination = [UInt16](repeating: 0, count: Int(length))
        continue
      }
      guard status.rawValue <= U_ZERO_ERROR.rawValue else { return nil }
      guard info.errors & ~ignoredErrors == 0 else { return nil }
      return String(decoding: destination[0..<Int(length)], as: UTF16.self)
    }
    return nil
  }
}

extension Unicode.Scalar {
  /// https://url.spec.whatwg.org/#forbidden-host-code-point
  var isForbiddenHostCodePoint: Bool {
    switch self {
    case "\u{0}", "\t", "\n", "\r", " ", "#", "/", ":", "<", ">", "?", "@", "[", "\\", "]", "^",
      "|":
      true
    default:
      false
    }
  }
}
