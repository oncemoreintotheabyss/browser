/// Percent-decoding: `%XX` sequences become the bytes they name.
/// https://url.spec.whatwg.org/#percent-decode
struct PercentDecoder: Sendable {
  /// Percent-decodes the UTF-8 encoding of a string.
  /// https://url.spec.whatwg.org/#string-percent-decode
  func decode(_ input: some StringProtocol) -> [UInt8] {
    decode(Array(input.utf8))
  }

  /// Percent-decodes a byte sequence. A `%` that is not followed by two hex
  /// digits is kept as it is.
  func decode(_ input: [UInt8]) -> [UInt8] {
    var output: [UInt8] = []
    output.reserveCapacity(input.count)
    var index = 0
    while index < input.count {
      if let decoded = decodedByte(in: input, at: index) {
        output.append(decoded)
        index += 3
      } else {
        output.append(input[index])
        index += 1
      }
    }
    return output
  }

  /// The byte named by a `%XX` sequence starting at `index`, if there is one.
  private func decodedByte(in input: [UInt8], at index: Int) -> UInt8? {
    guard input[index] == 0x25, index + 2 < input.count else { return nil }
    guard let high = ASCII.hexDigitValue(input[index + 1]) else { return nil }
    guard let low = ASCII.hexDigitValue(input[index + 2]) else { return nil }
    return high << 4 | low
  }
}
