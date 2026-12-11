/// The URL Standard's `application/x-www-form-urlencoded` parser, UTF-8.
///
/// https://url.spec.whatwg.org/#concept-urlencoded-parser
enum URLEncodedParser {
  static func parse(_ input: String) -> [URLSearchParams.Pair] {
    let sequences = Array(input.utf8).split(
      separator: UInt8(ascii: "&"), omittingEmptySubsequences: true)
    return sequences.map { sequence in
      let name: ArraySlice<UInt8>
      let value: ArraySlice<UInt8>
      if let equalsSign = sequence.firstIndex(of: UInt8(ascii: "=")) {
        name = sequence[..<equalsSign]
        value = sequence[(equalsSign + 1)...]
      } else {
        name = sequence
        value = []
      }
      return URLSearchParams.Pair(name: decoded(name), value: decoded(value))
    }
  }

  /// Plus signs as spaces, then percent-decoded, then decoded as UTF-8 with
  /// invalid sequences replaced by U+FFFD and a byte order mark kept.
  private static func decoded(_ bytes: ArraySlice<UInt8>) -> String {
    let spaced = bytes.map { $0 == UInt8(ascii: "+") ? UInt8(ascii: " ") : $0 }
    return String(decoding: percentDecoded(spaced), as: UTF8.self)
  }

  /// https://url.spec.whatwg.org/#percent-decode
  private static func percentDecoded(_ bytes: [UInt8]) -> [UInt8] {
    var output: [UInt8] = []
    var index = 0
    while index < bytes.count {
      if bytes[index] == UInt8(ascii: "%"), index + 2 < bytes.count,
        let high = hexadecimalValue(bytes[index + 1]),
        let low = hexadecimalValue(bytes[index + 2])
      {
        output.append(high << 4 | low)
        index += 3
      } else {
        output.append(bytes[index])
        index += 1
      }
    }
    return output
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
