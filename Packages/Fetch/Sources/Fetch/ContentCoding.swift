import Infra

/// The content codings Fetch decodes (RFC 9110 section 8.4.1). Apple's `Compression`
/// framework decodes raw DEFLATE (`COMPRESSION_ZLIB`, RFC 1951) and Brotli
/// (`COMPRESSION_BROTLI`, RFC 7932); gzip (RFC 1952) and zlib (RFC 1950), which wrap DEFLATE,
/// are unwrapped here. It has no Zstandard decoder, so `zstd` (RFC 8878) is decoded by the
/// `Zstandard` package.
///
/// https://www.rfc-editor.org/rfc/rfc9110#section-8.4.1
enum ContentCoding: Sendable, Equatable {
  case brotli
  case deflate
  case gzip
  case zstd

  /// The `Accept-Encoding` value HTTP-network-or-cache fetch sends: every coding decoded here,
  /// in the order Chromium sends them.
  static let acceptEncodingValue = "gzip, deflate, br, zstd"

  /// The coding a `Content-Encoding` token names, case-insensitively, or `nil` for one that is
  /// not decoded here. `x-gzip` is gzip (RFC 9110 section 8.4.1.3).
  init?(token: String) {
    switch token.asciiLowercased() {
    case "br": self = .brotli
    case "deflate": self = .deflate
    case "gzip", "x-gzip": self = .gzip
    case "zstd": self = .zstd
    default: return nil
    }
  }

  /// The codings of a response's `Content-Encoding` values, in the order they were applied,
  /// or `nil` when there are none to decode or one is unknown: Fetch's "handle content
  /// codings" returns the bytes as they are when the codings are not supported. `identity`
  /// means none.
  ///
  /// https://fetch.spec.whatwg.org/#handle-content-codings
  static func supported(_ values: [String]?) -> [ContentCoding]? {
    guard let values else { return nil }
    var codings: [ContentCoding] = []
    for value in values where value.asciiLowercased() != "identity" {
      guard let coding = ContentCoding(token: value) else { return nil }
      codings.append(coding)
    }
    return codings.isEmpty ? nil : codings
  }
}
