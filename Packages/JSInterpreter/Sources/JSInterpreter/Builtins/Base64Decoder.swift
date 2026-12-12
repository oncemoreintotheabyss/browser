/// FromBase64: decodes base64 text up to a number of bytes, keeping the
/// bytes of every whole chunk read before an error.
///
/// ECMA-262 section 23.3.3.2: <https://tc39.es/ecma262/#sec-frombase64>
struct Base64Decoder {
  enum Alphabet { case base64, base64URL }
  enum LastChunkHandling { case loose, strict, stopBeforePartial }

  let units: [UInt16]
  let alphabet: Alphabet
  let lastChunkHandling: LastChunkHandling
  let maximumLength: Int

  private var result = DecodedBytes()
  private var chunk: [UInt8] = []
  private var index = 0

  init(
    _ units: [UInt16],
    alphabet: Alphabet,
    lastChunkHandling: LastChunkHandling,
    maximumLength: Int = .max
  ) {
    self.units = units
    self.alphabet = alphabet
    self.lastChunkHandling = lastChunkHandling
    self.maximumLength = maximumLength
  }

  mutating func decode() -> DecodedBytes {
    if maximumLength == 0 { return result }
    while true {
      skipWhiteSpace()
      if index == units.count { return finishAtEnd() }
      let unit = units[index]
      index += 1
      if unit == 0x3D { return finishAtPadding() }
      guard let sextet = sextet(of: unit) else { return malformed() }
      let remaining = maximumLength - result.bytes.count
      if (remaining == 1 && chunk.count == 2) || (remaining == 2 && chunk.count == 3) {
        return result
      }
      chunk.append(sextet)
      if chunk.count == 4 {
        _ = appendChunk(checkingExtraBits: false)
        result.read = index
        if result.bytes.count == maximumLength { return result }
      }
    }
  }

  private mutating func finishAtEnd() -> DecodedBytes {
    if !chunk.isEmpty {
      switch lastChunkHandling {
      case .stopBeforePartial: return result
      case .strict: return malformed()
      case .loose:
        if chunk.count == 1 { return malformed() }
        _ = appendChunk(checkingExtraBits: false)
      }
    }
    result.read = units.count
    return result
  }

  private mutating func finishAtPadding() -> DecodedBytes {
    if chunk.count < 2 { return malformed() }
    skipWhiteSpace()
    if chunk.count == 2 {
      if index == units.count {
        return lastChunkHandling == .stopBeforePartial ? result : malformed()
      }
      if units[index] == 0x3D {
        index += 1
        skipWhiteSpace()
      }
    }
    if index < units.count { return malformed() }
    guard appendChunk(checkingExtraBits: lastChunkHandling == .strict) else { return malformed() }
    result.read = units.count
    return result
  }

  private mutating func malformed() -> DecodedBytes {
    result.isMalformed = true
    return result
  }

  /// DecodeBase64Chunk: appends the chunk's bytes, false when its unused
  /// bits are not zero and that is checked.
  private mutating func appendChunk(checkingExtraBits: Bool) -> Bool {
    let count = chunk.count
    while chunk.count < 4 { chunk.append(0) }
    let bits = chunk.reduce(UInt32(0)) { $0 << 6 | UInt32($1) }
    chunk = []
    let bytes = [UInt8(bits >> 16), UInt8(bits >> 8 & 0xFF), UInt8(bits & 0xFF)]
    let kept = count - 1
    if checkingExtraBits, kept < 3, bytes[kept] != 0 { return false }
    result.bytes += bytes[..<kept]
    return true
  }

  private mutating func skipWhiteSpace() {
    while index < units.count, [0x09, 0x0A, 0x0C, 0x0D, 0x20].contains(units[index]) {
      index += 1
    }
  }

  /// The six bits a code unit of the alphabet stands for.
  private func sextet(of unit: UInt16) -> UInt8? {
    switch unit {
    case 0x41...0x5A: UInt8(unit - 0x41)
    case 0x61...0x7A: UInt8(unit - 0x61 + 26)
    case 0x30...0x39: UInt8(unit - 0x30 + 52)
    case 0x2B: alphabet == .base64 ? 62 : nil
    case 0x2F: alphabet == .base64 ? 63 : nil
    case 0x2D: alphabet == .base64URL ? 62 : nil
    case 0x5F: alphabet == .base64URL ? 63 : nil
    default: nil
    }
  }
}
