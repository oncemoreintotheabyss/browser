import ScriptEngineInterface
import TextEncoding

/// `TextEncoding`'s decoders and UTF-8 encoder, as a page's `TextDecoder` and `TextEncoder`
/// ask for them through `ScriptEngineInterface`'s seam. Real rather than a fake, so that the
/// bindings' tests check what a page gets.
struct PageEncodings: TextEncodings {
  func makeDecoder(label: String, fatal: Bool, ignoreBOM: Bool) -> (any TextDecoding)? {
    TextEncoding.TextDecoder(label: label, fatal: fatal, ignoreBOM: ignoreBOM)
      .map(PageDecoder.init)
  }

  func decode(_ bytes: [UInt8], fallbackLabel: String) -> String {
    (Encoding(label: fallbackLabel) ?? .utf8).decode(bytes)
  }

  func utf8Encode(_ input: String) -> [UInt8] {
    Encoding.utf8Encode(input)
  }
}

/// One of `TextEncoding`'s `TextDecoder`s behind the seam.
struct PageDecoder: TextDecoding {
  var decoder: TextEncoding.TextDecoder

  var encoding: String { decoder.encoding.name.lowercased() }

  mutating func decode(_ bytes: [UInt8], stream: Bool) -> String? {
    try? decoder.decode(bytes, stream: stream)
  }
}
