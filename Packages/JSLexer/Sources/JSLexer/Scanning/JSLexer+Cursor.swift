/// Reading the source text: bytes, code points, and line bookkeeping.
extension JSLexer {
  /// The byte `distance` bytes ahead of `offset`, or `nil` past the end.
  func peek(_ distance: Int = 0) -> UInt8? {
    let index = offset + distance
    return index < source.count ? source[index] : nil
  }

  /// Whether the bytes at `offset` are exactly `bytes`.
  func isAt(_ bytes: [UInt8]) -> Bool {
    guard offset + bytes.count <= source.count else { return false }
    for index in bytes.indices where source[offset + index] != bytes[index] {
      return false
    }
    return true
  }

  /// The code point at `offset` and how many bytes encode it, or `nil` at the end. A surrogate code
  /// point is U+FFFD, which is in no token but a string literal, template, or regular expression.
  func peekScalar() -> (scalar: Unicode.Scalar, length: Int)? {
    guard let (codePoint, length) = peekCodePoint() else { return nil }
    return (Unicode.Scalar(codePoint) ?? "\u{FFFD}", length)
  }

  /// The code point at `offset`, which may be a surrogate, and how many bytes encode it, or `nil`
  /// at the end.
  func peekCodePoint() -> (codePoint: UInt32, length: Int)? {
    codePoint(at: offset)
  }

  /// The code point whose first byte is at `index`, and how many bytes encode it.
  private func codePoint(at index: Int) -> (codePoint: UInt32, length: Int)? {
    guard index < source.count else { return nil }
    let first = source[index]
    if first < 0x80 { return (UInt32(first), 1) }
    let length = first < 0xE0 ? 2 : first < 0xF0 ? 3 : 4
    var value = UInt32(first) & (0xFF >> (length + 1))
    for distance in 1..<length {
      let byte = index + distance < source.count ? source[index + distance] : 0
      value = value << 6 | UInt32(byte) & 0x3F
    }
    return (value, length)
  }

  /// The source text between two offsets.
  func text(from start: Int, to end: Int) -> String {
    String(validating: source[start..<end], as: UTF8.self) ?? ""
  }

  /// The source text between two offsets as UTF-16 code units, lone surrogates included.
  func codeUnits(from start: Int, to end: Int) -> [UInt16] {
    var codeUnits: [UInt16] = []
    var position = start
    while position < end {
      guard let (codePoint, length) = codePoint(at: position) else { break }
      Self.append(codePoint: codePoint, to: &codeUnits)
      position += length
    }
    return codeUnits
  }

  /// Records that the code point just consumed ended a line.
  mutating func startNewLine() {
    line += 1
    lineStartOffset = offset
  }

  /// Consumes a `LineTerminatorSequence` if one is at `offset`, and says whether it did.
  mutating func consumeLineTerminatorSequence() -> Bool {
    guard let length = lineTerminatorSequenceLength() else { return false }
    offset += length
    startNewLine()
    return true
  }

  /// The byte length of the `LineTerminatorSequence` at `offset`, or `nil` if there is none.
  func lineTerminatorSequenceLength() -> Int? {
    switch peek() {
    case ASCII.lineFeed: 1
    case ASCII.carriageReturn: peek(1) == ASCII.lineFeed ? 2 : 1
    case 0xE2: peek(1) == 0x80 && (peek(2) == 0xA8 || peek(2) == 0xA9) ? 3 : nil
    default: nil
    }
  }
}
