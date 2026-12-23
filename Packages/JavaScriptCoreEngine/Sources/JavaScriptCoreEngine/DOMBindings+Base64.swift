import ScriptEngineInterface

/// Native functions behind `atob()` and `btoa()`: the page's ``Base64Encoding`` decodes and
/// encodes, and `Bindings/Base64.js` checks the input and throws. Bytes cross as a byte
/// string, one code point per byte.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#atob
extension DOMBindings {
  func installBase64Functions() {
    define("hasBase64") { [unowned self] _ in .boolean(self.host.base64 != nil) }
    // `forgivingBase64Decode(data)`: the bytes, or `null` for failure.
    define("forgivingBase64Decode") { [unowned self] arguments in
      let bytes = self.host.base64?.forgivingBase64Decode(arguments.string(0))
      return .string(bytes.map(ByteString.string(of:)))
    }
    // `forgivingBase64Encode(bytes)`: the bytes as base64.
    define("forgivingBase64Encode") { [unowned self] arguments in
      let bytes = ByteString.bytes(of: arguments.string(0))
      return .string(self.host.base64?.forgivingBase64Encode(bytes))
    }
  }
}
