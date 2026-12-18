import ScriptEngineInterface

/// The page's text encodings, noting what the realm asked them to encode and which labels it
/// made decoders for, so that a test can tell the bindings went through the seam.
@MainActor
final class RecordingEncodings: TextEncodings {
  private(set) var encoded: [String] = []
  private(set) var decoderLabels: [String] = []
  /// The labels the realm decoded whole texts with, for `XMLHttpRequest`'s text response.
  private(set) var fallbackLabels: [String] = []

  func makeDecoder(label: String, fatal: Bool, ignoreBOM: Bool) -> (any TextDecoding)? {
    decoderLabels.append(label)
    return PageEncodings().makeDecoder(label: label, fatal: fatal, ignoreBOM: ignoreBOM)
  }

  func decode(_ bytes: [UInt8], fallbackLabel: String) -> String {
    fallbackLabels.append(fallbackLabel)
    return PageEncodings().decode(bytes, fallbackLabel: fallbackLabel)
  }

  func utf8Encode(_ input: String) -> [UInt8] {
    encoded.append(input)
    return PageEncodings().utf8Encode(input)
  }
}
