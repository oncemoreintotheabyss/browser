import Testing
import Zstandard

/// The fixtures were made with the `zstd` command-line tool: `plain.txt.zst` at level 19,
/// `two-frames.zst` that frame followed by one of "Hello, world!\n", `truncated.zst` its first
/// 20 bytes, and `window-32m.zst` "Hello, world!\n" from standard input with `--long=25`, so
/// its frame header asks for a 32 MiB window.
@Suite struct ZstandardDecoderTests {
  @Test func decompressesAFrame() throws {
    let decoded = try ZstandardDecoder.decompress(try Fixtures.bytes("plain.txt.zst"))

    #expect(decoded == (try Fixtures.bytes("plain.txt")))
  }

  @Test func decodesAPieceAtATime() throws {
    let encoded = try Fixtures.bytes("plain.txt.zst")
    let decoder = try ZstandardDecoder()
    var decoded: [UInt8] = []
    for byte in encoded { decoded += try decoder.decode([byte]) }
    try decoder.finish()

    #expect(decoded == (try Fixtures.bytes("plain.txt")))
  }

  @Test func emptyPiecesChangeNothing() throws {
    let decoder = try ZstandardDecoder()
    var decoded = try decoder.decode([])
    decoded += try decoder.decode(try Fixtures.bytes("plain.txt.zst"))
    decoded += try decoder.decode([])
    try decoder.finish()

    #expect(decoded == (try Fixtures.bytes("plain.txt")))
  }

  @Test func decodesFramesOneAfterAnother() throws {
    let decoded = try ZstandardDecoder.decompress(try Fixtures.bytes("two-frames.zst"))

    #expect(decoded == (try Fixtures.bytes("plain.txt")) + Array("Hello, world!\n".utf8))
  }

  @Test func rejectsDataThatEndsInsideAFrame() throws {
    #expect(throws: ZstandardError.truncated) {
      try ZstandardDecoder.decompress(try Fixtures.bytes("truncated.zst"))
    }
  }

  @Test func rejectsAWindowLargerThanTheLimit() throws {
    #expect(throws: ZstandardError.windowTooLarge) {
      try ZstandardDecoder.decompress(try Fixtures.bytes("window-32m.zst"))
    }
  }

  @Test func decodesALargeWindowWithinARaisedLimit() throws {
    let decoded = try ZstandardDecoder.decompress(
      try Fixtures.bytes("window-32m.zst"), maximumWindowSize: 32 * 1024 * 1024)

    #expect(decoded == Array("Hello, world!\n".utf8))
  }

  @Test func rejectsWhatIsNotZstandard() throws {
    #expect(throws: ZstandardError.self) {
      try ZstandardDecoder.decompress(try Fixtures.bytes("plain.txt"))
    }
  }

  @Test func decodesNothingToNothing() throws {
    #expect(try ZstandardDecoder.decompress([]) == [])
  }
}
