/// The URL Standard's "percent-decode" for bytes: `%` and two hex digits become that byte;
/// anything else, a lone `%` included, stays.
///
/// https://url.spec.whatwg.org/#percent-decode
enum PercentDecoding {
  static func decode(_ input: [UInt8]) -> [UInt8] {
    var output: [UInt8] = []
    output.reserveCapacity(input.count)
    var index = 0
    while index < input.count {
      let byte = input[index]
      if byte == 0x25, index + 2 < input.count,
        let high = hexValue(input[index + 1]), let low = hexValue(input[index + 2])
      {
        output.append(high << 4 | low)
        index += 3
      } else {
        output.append(byte)
        index += 1
      }
    }
    return output
  }

  private static func hexValue(_ byte: UInt8) -> UInt8? {
    switch byte {
    case 0x30...0x39: byte - 0x30
    case 0x41...0x46: byte - 0x41 + 10
    case 0x61...0x66: byte - 0x61 + 10
    default: nil
    }
  }
}

/// Infra's "forgiving-base64 decode".
///
/// https://infra.spec.whatwg.org/#forgiving-base64-decode
enum ForgivingBase64 {
  /// The bytes `data` encodes, or `nil` for failure.
  static func decode(_ data: String) -> [UInt8]? {
    // Step 1: remove ASCII whitespace.
    var scalars = data.unicodeScalars.filter { !"\t\n\u{0C}\r ".unicodeScalars.contains($0) }
    // Step 2: one or two trailing `=` go when the length is a multiple of 4.
    if scalars.count % 4 == 0 {
      if scalars.last == "=" { scalars.removeLast() }
      if scalars.last == "=" { scalars.removeLast() }
    }
    // Steps 3 and 4.
    guard scalars.count % 4 != 1 else { return nil }
    var sextets: [UInt8] = []
    for scalar in scalars {
      guard let sextet = sextet(scalar) else { return nil }
      sextets.append(sextet)
    }
    return bytes(from: sextets)
  }

  /// Steps 5 to 9: 6 bits at a time into a buffer, 8 bits out whenever it holds 24, and the
  /// 12 or 18 bits left at the end give one or two bytes.
  private static func bytes(from sextets: [UInt8]) -> [UInt8] {
    var output: [UInt8] = []
    var buffer: UInt32 = 0
    var bitCount = 0
    for sextet in sextets {
      buffer = buffer << 6 | UInt32(sextet)
      bitCount += 6
      if bitCount == 24 {
        output += [UInt8(buffer >> 16 & 0xFF), UInt8(buffer >> 8 & 0xFF), UInt8(buffer & 0xFF)]
        buffer = 0
        bitCount = 0
      }
    }
    if bitCount == 12 {
      output.append(UInt8(buffer >> 4 & 0xFF))
    } else if bitCount == 18 {
      output += [UInt8(buffer >> 10 & 0xFF), UInt8(buffer >> 2 & 0xFF)]
    }
    return output
  }

  private static func sextet(_ scalar: Unicode.Scalar) -> UInt8? {
    switch scalar {
    case "A"..."Z": UInt8(scalar.value - 0x41)
    case "a"..."z": UInt8(scalar.value - 0x61 + 26)
    case "0"..."9": UInt8(scalar.value - 0x30 + 52)
    case "+": 62
    case "/": 63
    default: nil
    }
  }
}
