public import TextEncoding

/// Turning a fetched stylesheet's bytes into text: CSS Syntax 3, section
/// 3.2, "decode" with the fallback encoding it determines.
///
/// https://drafts.csswg.org/css-syntax-3/#input-byte-stream
public enum CSSStylesheetDecoding {
  /// The first bytes of a `@charset` rule that names its encoding:
  /// `@charset "`.
  private static let charsetRuleStart = Array("@charset \"".utf8)

  /// How far into the stylesheet a `@charset` rule may end.
  private static let charsetRuleLimit = 1024

  /// `bytes` decoded: a byte order mark decides when there is one, and the
  /// fallback encoding otherwise.
  ///
  /// - Parameters:
  ///   - protocolEncodingLabel: The `charset` parameter of the response's
  ///     `Content-Type`, if any.
  ///   - environmentEncoding: The referring document's encoding, for a
  ///     stylesheet a document links to.
  public static func decode(
    _ bytes: [UInt8],
    protocolEncodingLabel: String? = nil,
    environmentEncoding: Encoding? = nil
  ) -> String {
    let fallback = fallbackEncoding(
      of: bytes,
      protocolEncodingLabel: protocolEncodingLabel,
      environmentEncoding: environmentEncoding
    )
    return fallback.decode(bytes)
  }

  /// "Determine the fallback encoding": the protocol's label, then a
  /// `@charset` rule's, then the environment's encoding, then UTF-8.
  ///
  /// https://drafts.csswg.org/css-syntax-3/#determine-the-fallback-encoding
  static func fallbackEncoding(
    of bytes: [UInt8],
    protocolEncodingLabel: String?,
    environmentEncoding: Encoding?
  ) -> Encoding {
    if let protocolEncodingLabel, let encoding = Encoding(label: protocolEncodingLabel) {
      return encoding
    }
    if let label = charsetRuleLabel(in: bytes), let encoding = Encoding(label: label) {
      return encoding == .utf16BE || encoding == .utf16LE ? .utf8 : encoding
    }
    return environmentEncoding ?? .utf8
  }

  /// The label of a `@charset "…";` rule at the very start of the first
  /// 1024 bytes, as bytes other than `"` and `;` between the quotes.
  static func charsetRuleLabel(in bytes: [UInt8]) -> String? {
    let prefix = bytes.prefix(charsetRuleLimit)
    guard prefix.starts(with: charsetRuleStart) else { return nil }
    var label: [UInt8] = []
    var index = prefix.startIndex + charsetRuleStart.count
    while index < prefix.endIndex {
      switch prefix[index] {
      case UInt8(ascii: "\""):
        let next = index + 1
        guard next < prefix.endIndex, prefix[next] == UInt8(ascii: ";") else { return nil }
        return String(decoding: label, as: Unicode.ASCII.self)
      case UInt8(ascii: ";"):
        return nil
      case let byte:
        label.append(byte)
      }
      index += 1
    }
    return nil
  }
}
