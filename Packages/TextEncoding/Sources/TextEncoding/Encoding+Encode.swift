extension Encoding {
  /// The "encode" hook: encodes `string` with this encoding's output
  /// encoding. A scalar value the encoding cannot represent becomes a decimal
  /// character reference, "&#8364;" for "€", as HTML form submission wants.
  ///
  /// https://encoding.spec.whatwg.org/#encode
  public func encode(_ string: String) -> [UInt8] {
    var encoder = StreamingEncoder(encoding: self)
    var output: [UInt8] = []
    encoder.encode(string.unicodeScalars, into: &output)
    return output
  }
}
