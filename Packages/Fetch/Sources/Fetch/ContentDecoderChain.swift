/// Decodes a body's content codings, a piece at a time, the last one applied first (RFC 9110
/// section 8.4).
final class ContentDecoderChain {
  /// In the order they are undone: the reverse of `Content-Encoding`'s.
  private let decoders: [ContentDecoder]

  /// `codings` in the order `Content-Encoding` lists them, the order they were applied.
  init(_ codings: [ContentCoding]) throws(ContentDecodingFailure) {
    var decoders: [ContentDecoder] = []
    for coding in codings.reversed() {
      decoders.append(try ContentDecoder(coding))
    }
    self.decoders = decoders
  }

  func decode(_ bytes: [UInt8]) throws(ContentDecodingFailure) -> [UInt8] {
    var output = bytes
    for decoder in decoders {
      output = try decoder.decode(output)
    }
    return output
  }

  /// The rest of the decoded body, once the encoded body has ended.
  func finish() throws(ContentDecodingFailure) -> [UInt8] {
    var output: [UInt8] = []
    for decoder in decoders {
      output = try decoder.decode(output)
      output += try decoder.finish()
    }
    return output
  }
}
