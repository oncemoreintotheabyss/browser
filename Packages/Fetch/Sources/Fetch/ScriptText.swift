import Foundation
import Infra

/// A response body as text, for ORB's last step: decoded the way a classic script's is
/// (a byte order mark first, then the `Content-Type`'s charset, then UTF-8, falling back to
/// a single-byte decoding), and checked as JSON.
enum ScriptText {
  /// The text, or nil when the bytes are not in the encoding they claim.
  static func decode(_ bytes: [UInt8], charset: String?) -> String? {
    if bytes.starts(with: [0xEF, 0xBB, 0xBF]) {
      return String(validating: bytes.dropFirst(3), as: UTF8.self)
    }
    if bytes.starts(with: [0xFE, 0xFF]) { return decode(bytes.dropFirst(2), .utf16BigEndian) }
    if bytes.starts(with: [0xFF, 0xFE]) { return decode(bytes.dropFirst(2), .utf16LittleEndian) }
    switch charset?.asciiLowercased() {
    // The Encoding standard's "utf-16" label is UTF-16LE.
    case "utf-16", "utf-16le": return decode(bytes[...], .utf16LittleEndian)
    case "utf-16be": return decode(bytes[...], .utf16BigEndian)
    default:
      // ISO 8859-1 decodes every byte; it differs from windows-1252 only in 0x80 to 0x9F,
      // which do not change whether a text parses.
      return String(validating: bytes, as: UTF8.self) ?? decode(bytes[...], .isoLatin1)
    }
  }

  private static func decode(_ bytes: ArraySlice<UInt8>, _ encoding: String.Encoding) -> String? {
    String(data: Data(bytes), encoding: encoding)
  }

  /// Whether `text` parses as JSON, a bare value such as `1` included.
  static func parsesAsJSON(_ text: String) -> Bool {
    (try? JSONSerialization.jsonObject(with: Data(text.utf8), options: .fragmentsAllowed)) != nil
  }
}
