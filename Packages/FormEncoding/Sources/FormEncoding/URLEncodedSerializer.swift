/// The URL Standard's `application/x-www-form-urlencoded` serializer, UTF-8.
///
/// https://url.spec.whatwg.org/#concept-urlencoded-serializer
enum URLEncodedSerializer {
  /// The pairs as `name=value`, joined by `&`.
  static func serialize(_ pairs: [(name: String, value: String)]) -> String {
    pairs.map { "\(encoded($0.name))=\(encoded($0.value))" }.joined(separator: "&")
  }

  /// The bytes of `text` in UTF-8, a space as `+`, and every byte outside
  /// ASCII alphanumerics and `*-._` percent-encoded: the
  /// `application/x-www-form-urlencoded` percent-encode set.
  static func encoded(_ text: String) -> String {
    var result = ""
    for byte in text.utf8 {
      switch byte {
      case UInt8(ascii: " "):
        result += "+"
      case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "A")...UInt8(ascii: "Z"),
        UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "*"), UInt8(ascii: "-"),
        UInt8(ascii: "."), UInt8(ascii: "_"):
        result.unicodeScalars.append(Unicode.Scalar(byte))
      default:
        result += "%" + String(byte, radix: 16, uppercase: true).leftPadded(to: 2)
      }
    }
    return result
  }
}

extension String {
  fileprivate func leftPadded(to width: Int) -> String {
    String(repeating: "0", count: max(0, width - count)) + self
  }
}
