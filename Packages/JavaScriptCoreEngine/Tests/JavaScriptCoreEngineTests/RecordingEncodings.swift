import ScriptEngineInterface

/// The page's text encodings, noting what the realm asked them to encode and which labels it
/// made decoders for, so that a test can tell the bindings went through the seam.
@MainActor
final class RecordingEncodings: TextEncodings {
  private(set) var encoded: [String] = []
  private(set) var decoderLabels: [String] = []

  func makeDecoder(label: String, fatal: Bool, ignoreBOM: Bool) -> (any TextDecoding)? {
    decoderLabels.append(label)
    return PageEncodings().makeDecoder(label: label, fatal: fatal, ignoreBOM: ignoreBOM)
  }

  func utf8Encode(_ input: String) -> [UInt8] {
    encoded.append(input)
    return PageEncodings().utf8Encode(input)
  }
}
