import TextEncoding

/// How sure the parser is of the encoding it decodes with. A tentative encoding may be
/// replaced when the parser meets a `meta` element that declares another; a certain one stays.
///
/// The standard's third value, irrelevant, is for input that is never decoded, which a loader
/// of bytes does not have.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#concept-encoding-confidence
public enum Confidence: Sendable, Equatable {
  case certain
  case tentative
}

/// An encoding with the confidence the encoding sniffing algorithm found it with.
public struct SniffedEncoding: Sendable, Equatable {
  public var encoding: Encoding
  public var confidence: Confidence

  public init(encoding: Encoding, confidence: Confidence) {
    self.encoding = encoding
    self.confidence = confidence
  }
}

/// The HTML standard's encoding sniffing algorithm: what a document's bytes are decoded with.
///
/// In order: a byte order mark (certain), the transport layer's `charset` (certain), the
/// prescan of the first 1024 bytes for a `meta` declaration (tentative), a same-origin parent
/// document's encoding (tentative), optionally a check for UTF-8 over the whole input
/// (tentative), then the default (tentative).
///
/// Not here: a user's override (step 2) and remembered encodings (step 7), which need a
/// browsing context.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#encoding-sniffing-algorithm
public struct EncodingSniffer: Sendable {
  /// The `charset` parameter of the `Content-Type` the document came with, a label.
  public var transportCharset: String?

  /// What step 6 returns: a same-origin parent document's encoding, when it is not UTF-16
  /// (`ParentDocument.encoding(inheritedBy:)`). It comes after the prescan, tentative.
  public var parentEncoding: Encoding?

  /// The encoding when nothing else says: windows-1252, the standard's suggestion for every
  /// locale it does not list.
  public var defaultEncoding: Encoding

  /// Whether input that is valid UTF-8 and not all ASCII is taken to be UTF-8 before the
  /// default applies. The standard allows it (step 8) and suggests it for local files.
  public var detectsUTF8: Bool

  /// Whether the prescan for a `meta` (and an XML declaration) runs: off for a text file, whose
  /// markup is text.
  var prescans = true

  public init(
    transportCharset: String? = nil,
    defaultEncoding: Encoding = .windows1252,
    detectsUTF8: Bool = false,
    parentEncoding: Encoding? = nil
  ) {
    self.transportCharset = transportCharset
    self.defaultEncoding = defaultEncoding
    self.detectsUTF8 = detectsUTF8
    self.parentEncoding = parentEncoding
  }

  /// The encoding and confidence for a document whose bytes are `bytes`.
  public func sniff(_ bytes: some Collection<UInt8>) -> SniffedEncoding {
    if let encoding = Encoding.sniffBOM(bytes) {
      return SniffedEncoding(encoding: encoding, confidence: .certain)
    }
    if let transportCharset, let encoding = Encoding(label: transportCharset) {
      return SniffedEncoding(encoding: encoding, confidence: .certain)
    }
    if prescans, let encoding = Prescan.encoding(of: bytes) {
      return SniffedEncoding(encoding: encoding, confidence: .tentative)
    }
    if let parentEncoding {
      return SniffedEncoding(encoding: parentEncoding, confidence: .tentative)
    }
    if detectsUTF8, Self.isUTF8WithNonASCII(bytes) {
      return SniffedEncoding(encoding: .utf8, confidence: .tentative)
    }
    return SniffedEncoding(encoding: defaultEncoding, confidence: .tentative)
  }

  private static func isUTF8WithNonASCII(_ bytes: some Collection<UInt8>) -> Bool {
    guard bytes.contains(where: { $0 > 0x7F }) else { return false }
    return (try? Encoding.utf8DecodeWithoutBOMOrFail(bytes)) != nil
  }
}
