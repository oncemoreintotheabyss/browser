/// What a decoder does with malformed input.
///
/// https://encoding.spec.whatwg.org/#error-mode
public enum DecoderErrorMode: Sendable, Hashable {
  /// Stop decoding and throw `DecodingFailure`.
  case fatal
  /// Emit U+FFFD REPLACEMENT CHARACTER and carry on.
  case replacement
}

/// Thrown by a decoder in `DecoderErrorMode.fatal` when the input is malformed.
public struct DecodingFailure: Error, Sendable, Hashable {
  /// The encoding whose decoder reported the error.
  public let encoding: Encoding
}

/// A decoder for one encoding that takes its input in chunks.
///
/// Feed it bytes as they arrive with `decode(_:)`; a sequence of bytes split
/// across two chunks is decoded as if the chunks were one. Pass `flush: true`
/// with the last chunk (or with no bytes) to tell it the input has ended.
///
/// It does nothing about byte order marks: U+FEFF comes out like any other
/// scalar value. Use `Encoding.decode(_:)` or `TextDecoder` for that.
///
///     var decoder = StreamingDecoder(encoding: .utf8)
///     var text = try decoder.decode([0xE2, 0x82])  // ""
///     text += try decoder.decode([0xAC], flush: true)  // "€"
///
/// https://encoding.spec.whatwg.org/#concept-encoding-process
public struct StreamingDecoder: Sendable {
  /// The encoding being decoded.
  public let encoding: Encoding
  /// What happens on malformed input.
  public let errorMode: DecoderErrorMode

  private var decoder: any ByteDecoder
  private var restored = RestoredBytes()
  /// Whether the decoder returned finished before end-of-queue.
  private var hasFinishedEarly = false

  /// Creates a decoder at the start of its input.
  public init(encoding: Encoding, errorMode: DecoderErrorMode = .replacement) {
    self.encoding = encoding
    self.errorMode = errorMode
    decoder = encoding.makeDecoder()
  }

  /// Decodes the next chunk of input and returns the text that is complete so far.
  ///
  /// - Parameters:
  ///   - bytes: The next bytes of the input. May be empty.
  ///   - flush: Whether the input ends after `bytes`. An incomplete sequence at
  ///     the end is then an error, and the decoder starts over: the next call
  ///     begins a new input.
  /// - Throws: `DecodingFailure` on malformed input in `DecoderErrorMode.fatal`.
  ///   The decoder then starts over. Never throws in `DecoderErrorMode.replacement`.
  public mutating func decode(
    _ bytes: some Sequence<UInt8>,
    flush: Bool = false
  ) throws(DecodingFailure) -> String {
    var output = String.UnicodeScalarView()
    guard process(bytes, flush: flush, into: &output) else {
      throw DecodingFailure(encoding: encoding)
    }
    return String(output)
  }

  /// Runs the decoder over `bytes`, appending what it decodes to `output`.
  ///
  /// Returns `false` when the decoder reported an error in fatal mode; the
  /// decoder has then started over and `output` is to be discarded.
  mutating func process(
    _ bytes: some Sequence<UInt8>,
    flush: Bool,
    into output: inout String.UnicodeScalarView
  ) -> Bool {
    guard !hasFinishedEarly else {
      if flush { startOver() }
      return true
    }

    var input = bytes.makeIterator()
    while true {
      let byte = restored.next() ?? input.next()
      if byte == nil && !flush { return true }

      switch decoder.handle(byte, restored: &restored) {
      case .continue:
        break
      case .error:
        guard errorMode == .replacement else {
          startOver()
          return false
        }
        output.append("\u{FFFD}")
      case .finished:
        finish(atEndOfInput: byte == nil || flush)
        return true
      case .scalar(let scalar):
        output.append(scalar)
      case .twoScalars(let first, let second):
        output.append(first)
        output.append(second)
      }
    }
  }

  /// The replacement decoder finishes before the input does; what is left of
  /// the input, in this chunk and in later ones, is then not decoded.
  private mutating func finish(atEndOfInput: Bool) {
    guard atEndOfInput else {
      hasFinishedEarly = true
      return
    }
    startOver()
  }

  private mutating func startOver() {
    decoder = encoding.makeDecoder()
    restored.removeAll()
    hasFinishedEarly = false
  }
}
