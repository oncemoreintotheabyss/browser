/// The Encoding Standard's decoders and its UTF-8 encoder, as a realm's `TextDecoder` and
/// `TextEncoder` classes need them.
///
/// The page supplies them, so that neither this seam nor a script engine depends on an
/// encoding implementation, and every encoding is decoded by one.
///
/// https://encoding.spec.whatwg.org/#api
public protocol TextEncodings {
  /// A `TextDecoder`'s decoder for the encoding `label` names, or nil when `label` names
  /// none or names the replacement encoding: the constructor throws a `RangeError` then.
  ///
  /// https://encoding.spec.whatwg.org/#dom-textdecoder
  func makeDecoder(label: String, fatal: Bool, ignoreBOM: Bool) -> (any TextDecoding)?

  /// `bytes` decoded by the Encoding Standard's "decode": a byte order mark at the start
  /// names the encoding and is dropped, else the encoding `fallbackLabel` names does, else
  /// UTF-8. Malformed bytes become U+FFFD. What `XMLHttpRequest`'s text response uses.
  ///
  /// https://encoding.spec.whatwg.org/#decode
  func decode(_ bytes: [UInt8], fallbackLabel: String) -> String

  /// `input` encoded as UTF-8. The engine has already made it a scalar value string.
  ///
  /// https://encoding.spec.whatwg.org/#utf-8-encode
  func utf8Encode(_ input: String) -> [UInt8]
}

/// One `TextDecoder`'s decoder: its encoding, error mode, and byte order mark handling, and
/// what it keeps between calls when a call streams.
///
/// https://encoding.spec.whatwg.org/#interface-textdecoder
public protocol TextDecoding {
  /// The encoding's name, lowercased, as the `encoding` getter returns it.
  var encoding: String { get }

  /// `bytes` decoded, or nil when the decoder's error mode is fatal and they are
  /// malformed: `decode()` throws a `TypeError` then, and the decoder starts over.
  /// `stream` is whether more input follows in a later call.
  ///
  /// https://encoding.spec.whatwg.org/#dom-textdecoder-decode
  mutating func decode(_ bytes: [UInt8], stream: Bool) -> String?
}
