extension MediaSignature {
  /// The signature for MP3 without ID3: an MPEG audio Layer III frame header, and another one
  /// where the first frame's size says the next frame starts.
  ///
  /// The standard's text has slips, read here as its intent: step 7 compares the frame size
  /// with `s - length`, which is never positive, so it is taken as `length - s`; "match an mp3
  /// header" needs both bytes of the frame sync (0xFF, then three set bits), not just one; it
  /// checks four bytes from `s`, not from 0; and "parse an mp3 frame" and "compute an mp3 frame
  /// size" give MPEG-1 (version 3) the MPEG-2 bitrates and MPEG-2 the MPEG-1 scale, so an
  /// MPEG-1 frame, the common MP3, is taken with "mp3-rates" and a scale of 144, and MPEG-2 and
  /// 2.5 with "mp2.5-rates" and 72.
  ///
  /// https://mimesniff.spec.whatwg.org/#signature-for-mp3-without-id3
  static func isMP3WithoutID3(_ sequence: [UInt8]) -> Bool {
    let length = sequence.count
    guard isMP3Header(sequence, at: 0) else { return false }
    let skippedBytes = mp3FrameSize(sequence, at: 0)
    guard skippedBytes >= 4, skippedBytes <= length else { return false }
    return isMP3Header(sequence, at: skippedBytes)
  }

  /// "Match an mp3 header".
  private static func isMP3Header(_ sequence: [UInt8], at start: Int) -> Bool {
    guard sequence.count - start >= 4 else { return false }
    guard sequence[start] == 0xFF, sequence[start + 1] & 0xE0 == 0xE0 else { return false }
    let layer = (sequence[start + 1] & 0x06) >> 1
    let bitRate = (sequence[start + 2] & 0xF0) >> 4
    let sampleRate = (sequence[start + 2] & 0x0C) >> 2
    guard layer != 0, bitRate != 15, sampleRate != 3 else { return false }
    // "final-layer", 4 - layer, must be 3.
    return 4 - layer == 3
  }

  /// "Parse an mp3 frame", then "compute an mp3 frame size".
  private static func mp3FrameSize(_ sequence: [UInt8], at start: Int) -> Int {
    let version = (sequence[start + 1] & 0x18) >> 3
    let bitRateIndex = Int((sequence[start + 2] & 0xF0) >> 4)
    let isMPEG1 = version == 3
    let bitRate = isMPEG1 ? mp3Rates[bitRateIndex] : mp25Rates[bitRateIndex]
    var sampleRate = sampleRates[Int((sequence[start + 2] & 0x0C) >> 2)]
    if version == 2 { sampleRate /= 2 }
    if version == 0 { sampleRate /= 4 }
    let pad = (sequence[start + 2] & 0x02) >> 1
    let scale = isMPEG1 ? 144 : 72
    var size = bitRate * scale / sampleRate
    if pad != 0 { size += 1 }
    return size
  }

  /// The "mp3-rates" table; index 15 is never read, since the header check refuses it.
  private static let mp3Rates = [
    0, 32000, 40000, 48000, 56000, 64000, 80000, 96000, 112000, 128000, 160000, 192000, 224000,
    256000, 320000, 0,
  ]

  /// The "mp2.5-rates" table.
  private static let mp25Rates = [
    0, 8000, 16000, 24000, 32000, 40000, 48000, 56000, 64000, 80000, 96000, 112000, 128000,
    144000, 160000, 0,
  ]

  /// The "samplerate" table; index 3 is never read.
  private static let sampleRates = [44100, 48000, 32000, 1]
}
