extension TypePattern {
  /// The audio or video type pattern table, in its order. MP4, WebM, and MP3 without ID3 are
  /// signatures the table cannot express; `MediaSignature` has them.
  ///
  /// https://mimesniff.spec.whatwg.org/#matching-an-audio-or-video-type-pattern
  static let audioOrVideo: [TypePattern] = [
    // "FORM", four bytes, "AIFF".
    riff(Array("FORM".utf8), Array("AIFF".utf8), essence: "audio/aiff"),
    // "ID3", the ID3v2-tagged MP3 signature.
    TypePattern(exactly: Array("ID3".utf8), essence: "audio/mpeg"),
    // "OggS" and NUL.
    TypePattern(exactly: Array("OggS".utf8) + [0x00], essence: "application/ogg"),
    // "MThd" and the number 6 in 32 bits, big-endian.
    TypePattern(exactly: Array("MThd".utf8) + [0, 0, 0, 6], essence: "audio/midi"),
    // "RIFF", four bytes, "AVI ".
    riff(Array("RIFF".utf8), Array("AVI ".utf8), essence: "video/avi"),
    // "RIFF", four bytes, "WAVE".
    riff(Array("RIFF".utf8), Array("WAVE".utf8), essence: "audio/wave"),
    // "fLaC", the FLAC signature: not in the standard yet, the row whatwg/mimesniff#219 adds.
    TypePattern(exactly: Array("fLaC".utf8), essence: "audio/flac"),
  ]

  /// A four-byte chunk name, four bytes of any value, and a four-byte form type.
  private static func riff(_ chunk: [UInt8], _ form: [UInt8], essence: String) -> TypePattern {
    TypePattern(
      bytes: BytePattern(
        pattern: chunk + [0, 0, 0, 0] + form,
        mask: [0xFF, 0xFF, 0xFF, 0xFF, 0, 0, 0, 0, 0xFF, 0xFF, 0xFF, 0xFF]
      ),
      essence: essence
    )
  }
}
