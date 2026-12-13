/// Rewrites JSON escapes that name a lone surrogate into the escape for
/// U+FFFD REPLACEMENT CHARACTER.
///
/// Some upstream files hold lone surrogates on purpose. JavaScript passes
/// such strings to `new URL()` as a USVString, which turns each lone
/// surrogate into U+FFFD; a Swift `String` cannot hold one at all, and
/// Foundation's JSON parser rejects the file. Doing the USVString conversion
/// on the JSON text gives the tests the same input a browser would see.
struct LoneSurrogateReplacer {
  private let backslash = UInt8(ascii: "\\")
  private let escapeLength = 6

  func replacingLoneSurrogates(in json: [UInt8]) -> [UInt8] {
    var output: [UInt8] = []
    output.reserveCapacity(json.count)
    var index = 0
    while index < json.count {
      guard json[index] == backslash, index + 1 < json.count else {
        output.append(json[index])
        index += 1
        continue
      }
      guard let unit = codeUnit(in: json, at: index) else {
        // Another escape, such as `\n` or `\\`: two bytes, copied as they are.
        output.append(contentsOf: json[index...index + 1])
        index += 2
        continue
      }

      let isHighSurrogate = (0xD800...0xDBFF).contains(unit)
      let isLowSurrogate = (0xDC00...0xDFFF).contains(unit)
      let nextUnit = codeUnit(in: json, at: index + escapeLength)
      if isHighSurrogate, let nextUnit, (0xDC00...0xDFFF).contains(nextUnit) {
        output.append(contentsOf: json[index..<index + 2 * escapeLength])
        index += 2 * escapeLength
      } else if isHighSurrogate || isLowSurrogate {
        output.append(contentsOf: Array("\\uFFFD".utf8))
        index += escapeLength
      } else {
        output.append(contentsOf: json[index..<index + escapeLength])
        index += escapeLength
      }
    }
    return output
  }

  /// The UTF-16 code unit of a `\uXXXX` escape starting at `index`, if there
  /// is one.
  private func codeUnit(in json: [UInt8], at index: Int) -> UInt16? {
    guard index + escapeLength <= json.count else { return nil }
    guard json[index] == backslash, json[index + 1] == UInt8(ascii: "u") else { return nil }
    let digits = String(decoding: json[index + 2..<index + escapeLength], as: Unicode.ASCII.self)
    return UInt16(digits, radix: 16)
  }
}
