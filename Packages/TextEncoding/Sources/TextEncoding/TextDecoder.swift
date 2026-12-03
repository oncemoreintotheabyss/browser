/// The state and behaviour of the JavaScript `TextDecoder` object, for a
/// binding layer to wrap.
///
/// It differs from `Encoding.decode(_:)` in how it treats a byte order mark:
/// it never switches encoding, and it removes a leading U+FEFF from the output
/// of UTF-8 and UTF-16BE/LE unless `ignoreBOM` is set.
///
///     var decoder = TextDecoder(label: "utf-8")!
///     var text = try decoder.decode([0xE2, 0x82], stream: true)  // ""
///     text += try decoder.decode([0xAC])  // "€"
///
/// https://encoding.spec.whatwg.org/#interface-textdecoder
public struct TextDecoder: Sendable {
  /// The encoding being decoded. The JavaScript `encoding` getter returns its
  /// `name`, ASCII-lowercased.
  public let encoding: Encoding
  /// Whether malformed input throws instead of becoming U+FFFD.
  public let fatal: Bool
  /// Whether a leading byte order mark is kept in the output.
  public let ignoreBOM: Bool

  private var decoder: StreamingDecoder
  private var hasSeenBOM = false
  private var doNotFlush = false

  /// Creates a decoder for the encoding a label names.
  ///
  /// Returns `nil` when `label` is not a label or is a label for the
  /// replacement encoding; the JavaScript constructor throws a `RangeError` then.
  public init?(label: String = "utf-8", fatal: Bool = false, ignoreBOM: Bool = false) {
    guard let encoding = Encoding(label: label), encoding != .replacement else { return nil }
    self.encoding = encoding
    self.fatal = fatal
    self.ignoreBOM = ignoreBOM
    decoder = StreamingDecoder(encoding: encoding, errorMode: fatal ? .fatal : .replacement)
  }

  /// Decodes `bytes` and returns the text.
  ///
  /// - Parameters:
  ///   - bytes: The input, or the next chunk of it.
  ///   - stream: Whether more input follows in a later call. Call once more
  ///     with `stream` false (with or without bytes) to end the input.
  /// - Throws: `DecodingFailure` on malformed input when `fatal` is set; the
  ///   JavaScript method throws a `TypeError` then. The decoder starts over.
  public mutating func decode(
    _ bytes: some Sequence<UInt8> = EmptyCollection<UInt8>(),
    stream: Bool = false
  ) throws(DecodingFailure) -> String {
    if !doNotFlush { hasSeenBOM = false }
    doNotFlush = stream

    var output = String.UnicodeScalarView()
    guard decoder.process(bytes, flush: !stream, into: &output) else {
      doNotFlush = false
      throw DecodingFailure(encoding: encoding)
    }
    return serialize(output)
  }

  /// https://encoding.spec.whatwg.org/#concept-td-serialize
  private mutating func serialize(_ output: String.UnicodeScalarView) -> String {
    guard let first = output.first, removesBOM, !hasSeenBOM else { return String(output) }
    hasSeenBOM = true
    guard first == "\u{FEFF}" else { return String(output) }
    return String(String.UnicodeScalarView(output.dropFirst()))
  }

  private var removesBOM: Bool {
    guard !ignoreBOM else { return false }
    return encoding == .utf8 || encoding == .utf16BE || encoding == .utf16LE
  }
}
