import Infra
import TextEncoding

/// A response body as text, for ORB's last step: decoded the way a classic script's is, with
/// TextEncoding (a byte order mark first, then the `Content-Type`'s charset, then UTF-8,
/// malformed bytes becoming U+FFFD), and checked as JSON.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#fetch-a-classic-script
enum ScriptText {
  /// The text. The fallback is UTF-8: ORB has no document whose encoding to fall back to.
  static func decode(_ bytes: [UInt8], charset: String?) -> String? {
    let encoding = charset.flatMap { Encoding(label: $0) } ?? .utf8
    return encoding.decode(bytes)
  }

  /// Whether `text` parses as JSON, a bare value such as `1` included.
  static func parsesAsJSON(_ text: String) -> Bool {
    InfraValue.parseJSONString(text) != nil
  }
}
