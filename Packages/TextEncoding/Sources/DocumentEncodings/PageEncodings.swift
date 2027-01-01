public import ScriptEngineInterface
import TextEncoding

/// This package's decoders and UTF-8 encoder, as a page's `TextDecoder` and `TextEncoder`
/// ask for them through `ScriptEngineInterface`'s seam.
public struct PageEncodings: TextEncodings {
  public init() {}

  public func makeDecoder(label: String, fatal: Bool, ignoreBOM: Bool) -> (any TextDecoding)? {
    TextEncoding.TextDecoder(label: label, fatal: fatal, ignoreBOM: ignoreBOM)
      .map(PageDecoder.init)
  }

  public func decode(_ bytes: [UInt8], fallbackLabel: String) -> String {
    (Encoding(label: fallbackLabel) ?? .utf8).decode(bytes)
  }

  public func utf8Encode(_ input: String) -> [UInt8] {
    Encoding.utf8Encode(input)
  }
}

/// One of this package's `TextDecoder`s behind the seam.
public struct PageDecoder: TextDecoding {
  var decoder: TextEncoding.TextDecoder

  public var encoding: String { decoder.encoding.name.lowercased() }

  public mutating func decode(_ bytes: [UInt8], stream: Bool) -> String? {
    try? decoder.decode(bytes, stream: stream)
  }
}
