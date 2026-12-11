/// An encoder for one encoding, for callers that handle errors themselves,
/// such as the URL parser's "percent-encode after encoding".
///
/// It encodes with the output encoding: replacement, UTF-16BE, and UTF-16LE
/// encode as UTF-8. Keep one instance for the whole input, since an encoder
/// can have state (ISO-2022-JP's does).
///
///     var encoder = StreamingEncoder(encoding: .eucKR)
///     var scalars = "A€".unicodeScalars.makeIterator()
///     var bytes: [UInt8] = []
///     while let unencodable = encoder.encodeOrFail(&scalars, into: &bytes) {
///       // handle `unencodable`, then carry on with the rest
///     }
///
/// https://encoding.spec.whatwg.org/#encode-or-fail
public struct StreamingEncoder: Sendable {
  /// The encoding being encoded to: the output encoding of the one asked for.
  public let encoding: Encoding

  private var encoder: any ScalarEncoder

  /// Creates an encoder at the start of its input.
  public init(encoding: Encoding) {
    self.encoding = encoding.outputEncoding
    encoder = self.encoding.makeEncoder()
  }

  /// "Encode or fail": encodes scalar values from `input` into `output` until
  /// one cannot be encoded, and returns that one; `input` is then positioned
  /// after it, so a later call carries on. Returns `nil` once `input` has
  /// ended and the encoder has finished.
  public mutating func encodeOrFail(
    _ input: inout some IteratorProtocol<Unicode.Scalar>,
    into output: inout [UInt8]
  ) -> Unicode.Scalar? {
    while let scalar = input.next() {
      if case .error(let unencodable) = process(scalar, into: &output) { return unencodable }
    }
    // End-of-queue. An encoder may emit bytes for it before it finishes.
    while true {
      switch process(nil, into: &output) {
      case .byte, .bytes, .bytesThenRestore: continue
      case .error, .finished: return nil
      }
    }
  }

  /// Encodes `input` and end-of-queue into `output` in the "html" error mode:
  /// a scalar value the encoding cannot represent is encoded as a decimal
  /// character reference instead, "&#8364;" for "€".
  ///
  /// https://encoding.spec.whatwg.org/#concept-encoding-process
  mutating func encode(_ input: some Sequence<Unicode.Scalar>, into output: inout [UInt8]) {
    var scalars = input.makeIterator()
    while let unencodable = encodeOrFail(&scalars, into: &output) {
      // A character reference is ASCII, which every encoder can encode.
      for character in "&#\(unencodable.value);".unicodeScalars {
        _ = process(character, into: &output)
      }
    }
  }

  /// Runs the handler on one item of input, again for as long as it restores
  /// the item, and appends the bytes it returns.
  private mutating func process(
    _ scalar: Unicode.Scalar?,
    into output: inout [UInt8]
  ) -> EncoderResult {
    while true {
      let result = encoder.handle(scalar)
      switch result {
      case .byte(let byte): output.append(byte)
      case .bytes(let bytes): output.append(contentsOf: bytes)
      case .bytesThenRestore(let bytes):
        output.append(contentsOf: bytes)
        continue
      case .error, .finished: break
      }
      return result
    }
  }
}
