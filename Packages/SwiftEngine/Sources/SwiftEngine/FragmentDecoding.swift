/// How a URL's fragment is decoded before it is matched a second time
/// against identifiers and anchor names.
///
/// https://html.spec.whatwg.org/multipage/browsing-the-web.html#the-indicated-part-of-the-document
enum FragmentDecoding {
  /// `fragment` percent-decoded, then decoded as UTF-8 with invalid bytes
  /// replaced. A `%` not followed by two hexadecimal digits is kept as it
  /// is, as the URL standard's percent-decode does.
  ///
  /// https://url.spec.whatwg.org/#percent-decode
  static func percentDecoded(_ fragment: String) -> String {
    let input = Array(fragment.utf8)
    var output: [UInt8] = []
    var index = 0
    while index < input.count {
      if input[index] == UInt8(ascii: "%"), index + 2 < input.count,
        let high = hexadecimalValue(input[index + 1]),
        let low = hexadecimalValue(input[index + 2])
      {
        output.append(high << 4 | low)
        index += 3
      } else {
        output.append(input[index])
        index += 1
      }
    }
    return String(decoding: output, as: UTF8.self)
  }

  private static func hexadecimalValue(_ byte: UInt8) -> UInt8? {
    switch byte {
    case UInt8(ascii: "0")...UInt8(ascii: "9"): byte - UInt8(ascii: "0")
    case UInt8(ascii: "a")...UInt8(ascii: "f"): byte - UInt8(ascii: "a") + 10
    case UInt8(ascii: "A")...UInt8(ascii: "F"): byte - UInt8(ascii: "A") + 10
    default: nil
    }
  }
}
