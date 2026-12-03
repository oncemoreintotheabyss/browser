extension Encoding {
  /// Decodes `bytes`, using this encoding unless a byte order mark says otherwise.
  ///
  /// A UTF-8 or UTF-16BE/LE byte order mark at the start overrides the
  /// receiver and is not part of the result. Malformed input becomes U+FFFD.
  /// This is the legacy hook; new formats use `utf8Decode(_:)`.
  ///
  /// https://encoding.spec.whatwg.org/#decode
  public func decode(_ bytes: some Sequence<UInt8>) -> String {
    var input = bytes.makeIterator()
    var firstThreeBytes: [UInt8] = []
    while firstThreeBytes.count < 3, let byte = input.next() {
      firstThreeBytes.append(byte)
    }

    var encoding = self
    if let bomEncoding = Encoding.sniffBOM(firstThreeBytes) {
      encoding = bomEncoding
      firstThreeBytes.removeFirst(bomEncoding.byteOrderMarkLength)
    }

    return encoding.decodeWithoutBOMHandling(firstThreeBytes, IteratorSequence(input))
  }

  /// Decodes `bytes` as UTF-8, removing a UTF-8 byte order mark at the start.
  /// Malformed input becomes U+FFFD.
  ///
  /// https://encoding.spec.whatwg.org/#utf-8-decode
  public static func utf8Decode(_ bytes: some Sequence<UInt8>) -> String {
    var input = bytes.makeIterator()
    var firstThreeBytes: [UInt8] = []
    while firstThreeBytes.count < 3, let byte = input.next() {
      firstThreeBytes.append(byte)
    }
    if firstThreeBytes == [0xEF, 0xBB, 0xBF] { firstThreeBytes = [] }
    return Encoding.utf8.decodeWithoutBOMHandling(firstThreeBytes, IteratorSequence(input))
  }

  /// Decodes `bytes` as UTF-8, keeping a byte order mark as U+FEFF.
  /// Malformed input becomes U+FFFD.
  ///
  /// https://encoding.spec.whatwg.org/#utf-8-decode-without-bom
  public static func utf8DecodeWithoutBOM(_ bytes: some Sequence<UInt8>) -> String {
    Encoding.utf8.decodeWithoutBOMHandling([], bytes)
  }

  /// Decodes `bytes` as UTF-8, keeping a byte order mark as U+FEFF.
  ///
  /// - Throws: `DecodingFailure` when the input is malformed.
  ///
  /// https://encoding.spec.whatwg.org/#utf-8-decode-without-bom-or-fail
  public static func utf8DecodeWithoutBOMOrFail(
    _ bytes: some Sequence<UInt8>
  ) throws(DecodingFailure) -> String {
    var decoder = StreamingDecoder(encoding: .utf8, errorMode: .fatal)
    return try decoder.decode(bytes, flush: true)
  }

  /// Encodes `string` as UTF-8. This cannot fail.
  ///
  /// https://encoding.spec.whatwg.org/#utf-8-encode
  public static func utf8Encode(_ string: String) -> [UInt8] {
    Array(string.utf8)
  }

  /// Processes `head` followed by `rest` with a new instance of this
  /// encoding's decoder in replacement mode.
  private func decodeWithoutBOMHandling(
    _ head: [UInt8],
    _ rest: some Sequence<UInt8>
  ) -> String {
    var decoder = StreamingDecoder(encoding: self, errorMode: .replacement)
    var output = String.UnicodeScalarView()
    _ = decoder.process(head, flush: false, into: &output)
    _ = decoder.process(rest, flush: true, into: &output)
    return String(output)
  }
}
