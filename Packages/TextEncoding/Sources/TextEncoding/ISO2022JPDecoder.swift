/// ISO-2022-JP's decoder: a state machine switched by escape sequences
/// between ASCII, JIS X 0201 Roman, half-width katakana, and JIS X 0208.
///
/// `hasOutput` is the standard's "ISO-2022-JP output" flag. It makes an escape
/// sequence that directly follows another one, with nothing decoded between
/// them, an error.
///
/// https://encoding.spec.whatwg.org/#iso-2022-jp-decoder
struct ISO2022JPDecoder: ByteDecoder {
  private enum State {
    case ascii
    case escape
    case escapeStart
    case katakana
    case leadingByte
    case roman
    case trailingByte
  }

  private var state = State.ascii
  private var outputState = State.ascii
  private var leading: UInt8 = 0x00
  private var hasOutput = false

  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    switch state {
    case .ascii: handleASCII(byte)
    case .escape: handleEscape(byte, restored: &restored)
    case .escapeStart: handleEscapeStart(byte, restored: &restored)
    case .katakana: handleKatakana(byte)
    case .leadingByte: handleLeadingByte(byte)
    case .roman: handleRoman(byte)
    case .trailingByte: handleTrailingByte(byte)
    }
  }

  private mutating func handleASCII(_ byte: UInt8?) -> DecoderResult {
    switch byte {
    case nil:
      return .finished
    case 0x1B:
      state = .escapeStart
      return .continue
    case 0x0E, 0x0F, .some(0x80...0xFF):
      hasOutput = false
      return .error
    case .some(let byte):
      hasOutput = false
      return .scalar(Unicode.Scalar(byte))
    }
  }

  private mutating func handleRoman(_ byte: UInt8?) -> DecoderResult {
    switch byte {
    case nil:
      return .finished
    case 0x1B:
      state = .escapeStart
      return .continue
    case 0x5C:
      hasOutput = false
      return .scalar("\u{A5}")
    case 0x7E:
      hasOutput = false
      return .scalar("\u{203E}")
    case 0x0E, 0x0F, .some(0x80...0xFF):
      hasOutput = false
      return .error
    case .some(let byte):
      hasOutput = false
      return .scalar(Unicode.Scalar(byte))
    }
  }

  private mutating func handleKatakana(_ byte: UInt8?) -> DecoderResult {
    switch byte {
    case nil:
      return .finished
    case 0x1B:
      state = .escapeStart
      return .continue
    case .some(let byte) where (0x21...0x5F).contains(byte):
      hasOutput = false
      guard let scalar = Unicode.Scalar(0xFF61 - 0x21 + UInt32(byte)) else { return .error }
      return .scalar(scalar)
    default:
      hasOutput = false
      return .error
    }
  }

  private mutating func handleLeadingByte(_ byte: UInt8?) -> DecoderResult {
    switch byte {
    case nil:
      return .finished
    case 0x1B:
      state = .escapeStart
      return .continue
    case .some(let byte) where (0x21...0x7E).contains(byte):
      hasOutput = false
      leading = byte
      state = .trailingByte
      return .continue
    default:
      hasOutput = false
      return .error
    }
  }

  private mutating func handleTrailingByte(_ byte: UInt8?) -> DecoderResult {
    switch byte {
    case 0x1B:
      state = .escapeStart
      return .error
    case .some(let byte) where (0x21...0x7E).contains(byte):
      state = .leadingByte
      let pointer = (Int(leading) - 0x21) * 94 + Int(byte) - 0x21
      guard let scalar = CodePointIndex.jis0208.scalar(pointer: pointer) else { return .error }
      return .scalar(scalar)
    default:
      state = .leadingByte
      return .error
    }
  }

  private mutating func handleEscapeStart(
    _ byte: UInt8?,
    restored: inout RestoredBytes
  ) -> DecoderResult {
    if let byte, byte == 0x24 || byte == 0x28 {
      leading = byte
      state = .escape
      return .continue
    }
    restored.restore(byte)
    hasOutput = false
    state = outputState
    return .error
  }

  private mutating func handleEscape(
    _ byte: UInt8?,
    restored: inout RestoredBytes
  ) -> DecoderResult {
    let leading = self.leading
    self.leading = 0x00

    if let newState = Self.state(afterEscape: leading, byte) {
      state = newState
      outputState = newState
      let hadOutput = hasOutput
      hasOutput = true
      return hadOutput ? .error : .continue
    }

    if let byte {
      restored.restore([leading, byte])
    } else {
      restored.restore(leading)
    }
    hasOutput = false
    state = outputState
    return .error
  }

  /// The state an escape sequence switches to, given its two bytes after 0x1B.
  private static func state(afterEscape leading: UInt8, _ byte: UInt8?) -> State? {
    switch (leading, byte) {
    case (0x28, 0x42): .ascii
    case (0x28, 0x4A): .roman
    case (0x28, 0x49): .katakana
    case (0x24, 0x40), (0x24, 0x42): .leadingByte
    default: nil
    }
  }
}
