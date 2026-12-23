import JavaScriptCore
import ScriptEngineInterface

/// Native functions that decode and encode text with the page's ``TextEncodings``, for
/// `TextDecoder` and `TextEncoder`. Bytes cross as a byte string, one code point per byte.
///
/// https://encoding.spec.whatwg.org/#api
extension DOMBindings {
  func installTextEncodingFunctions() {
    define("hasTextEncodings") { [unowned self] _ in .boolean(self.host.encodings != nil) }
    // `makeTextDecoder(label, fatal, ignoreBOM)`: the decoder, held by the script, or
    // `null` when the label names no encoding a `TextDecoder` can have.
    define("makeTextDecoder") { [unowned self] arguments in
      let decoder = self.host.encodings?.makeDecoder(
        label: arguments.string(0), fatal: arguments.boolean(1),
        ignoreBOM: arguments.boolean(2))
      return .object(decoder.map(NativeTextDecoder.init))
    }
    define("textDecoderEncoding") { arguments in
      .string(arguments.textDecoder(0)?.decoder.encoding)
    }
    // `decodeText(decoder, bytes, stream)`: the text, or `null` when a fatal decoder meets
    // malformed bytes.
    define("decodeText") { arguments in
      let bytes = ByteString.bytes(of: arguments.string(1))
      return .string(arguments.textDecoder(0)?.decoder.decode(bytes, stream: arguments.boolean(2)))
    }
    // `decodeWhole(bytes, fallbackLabel)`: the Encoding Standard's "decode", where a byte
    // order mark overrides the label, for `XMLHttpRequest`'s text response.
    define("decodeWhole") { [unowned self] arguments in
      let bytes = ByteString.bytes(of: arguments.string(0))
      return .string(self.host.encodings?.decode(bytes, fallbackLabel: arguments.string(1)))
    }
    define("utf8Encode") { [unowned self] arguments in
      let bytes = self.host.encodings?.utf8Encode(arguments.string(0))
      return .string(bytes.map(ByteString.string(of:)))
    }
  }
}

/// A `TextDecoder`'s decoder as its script holds it: the wrapper keeps it alive for as long
/// as the `TextDecoder` is.
@MainActor
final class NativeTextDecoder: NSObject {
  var decoder: any TextDecoding

  init(_ decoder: any TextDecoding) {
    self.decoder = decoder
  }
}

extension NativeArguments {
  func textDecoder(_ index: Int) -> NativeTextDecoder? {
    guard index < values.count else { return nil }
    return values[index].toObject() as? NativeTextDecoder
  }
}
