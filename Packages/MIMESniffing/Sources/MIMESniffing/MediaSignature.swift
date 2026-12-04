/// The audio and video signatures the pattern table cannot express: MP4, WebM, and MP3 without
/// an ID3 tag.
///
/// https://mimesniff.spec.whatwg.org/#matching-an-audio-or-video-type-pattern
enum MediaSignature {
  /// https://mimesniff.spec.whatwg.org/#signature-for-mp4
  static func isMP4(_ sequence: [UInt8]) -> Bool {
    let length = sequence.count
    guard length >= 12 else { return false }
    let boxSize = sequence[0..<4].reduce(0) { $0 << 8 | Int($1) }
    guard length >= boxSize, boxSize % 4 == 0 else { return false }
    guard Array(sequence[4..<8]) == Array("ftyp".utf8) else { return false }
    let mp4 = Array("mp4".utf8)
    if Array(sequence[8..<11]) == mp4 { return true }
    // Step 8 skips the four bytes of the major brand's version.
    var bytesRead = 16
    while bytesRead < boxSize {
      if Array(sequence[bytesRead..<bytesRead + 3]) == mp4 { return true }
      bytesRead += 4
    }
    return false
  }

  /// https://mimesniff.spec.whatwg.org/#signature-for-webm
  static func isWebM(_ sequence: [UInt8]) -> Bool {
    let length = sequence.count
    guard length >= 4, Array(sequence[0..<4]) == [0x1A, 0x45, 0xDF, 0xA3] else { return false }
    var iter = 4
    while iter < length, iter < 38 {
      if iter + 1 < length, sequence[iter] == 0x42, sequence[iter + 1] == 0x82 {
        iter += 2
        guard iter < length else { return false }
        iter += vintSize(sequence, at: iter)
        guard iter < length - 4 else { return false }
        if isPaddedWebM(sequence, at: iter) { return true }
      }
      iter += 1
    }
    return false
  }

  /// "Parse a vint": the number of bytes the variable-length integer at `start` takes, which
  /// is one more than the leading zero bits of its first byte, at most 8. The standard counts
  /// from `index` 0; it means the vint's own first byte.
  private static func vintSize(_ sequence: [UInt8], at start: Int) -> Int {
    var mask: UInt8 = 128
    var numberSize = 1
    while numberSize < 8, numberSize < sequence.count - start {
      if sequence[start] & mask != 0 { break }
      mask >>= 1
      numberSize += 1
    }
    return numberSize
  }

  /// "Matching a padded sequence" for "webm": bytes of 0x00, then "webm", from `offset`.
  private static func isPaddedWebM(_ sequence: [UInt8], at offset: Int) -> Bool {
    var position = offset
    while position < sequence.count, sequence[position] == 0x00 {
      position += 1
    }
    let webm = Array("webm".utf8)
    guard position + webm.count <= sequence.count else { return false }
    return Array(sequence[position..<position + webm.count]) == webm
  }
}
