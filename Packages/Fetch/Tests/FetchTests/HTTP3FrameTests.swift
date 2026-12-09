import Testing

@testable import Fetch

/// QUIC's variable-length integers (RFC 9000 Appendix A.1) and HTTP/3 frames (RFC 9114
/// section 7), parsed from a recorded server's bytes delivered in any pieces.
@Suite struct HTTP3FrameTests {
  @Test(
    arguments: [
      ([0xC2, 0x19, 0x7C, 0x5E, 0xFF, 0x14, 0xE8, 0x8C], UInt64(151_288_809_941_952_652)),
      ([0x9D, 0x7F, 0x3E, 0x7D], 494_878_333),
      ([0x7B, 0xBD], 15_293),
      ([0x25], 37),
      ([0x40, 0x25], 37),
    ] as [([UInt8], UInt64)])
  func decodesRFC9000sExamples(bytes: [UInt8], value: UInt64) {
    var index = 0
    #expect(QUICVarint.decode(bytes, at: &index) == value)
    #expect(index == bytes.count)
  }

  @Test(arguments: [0, 63, 64, 16_383, 16_384, 1_073_741_823, 1_073_741_824, QUICVarint.maximum])
  func encodesInTheFewestOctets(value: UInt64) {
    let bytes = QUICVarint.encode(value)
    var index = 0
    #expect(QUICVarint.decode(bytes, at: &index) == value)
    #expect(bytes.count == (value < 64 ? 1 : value < 16_384 ? 2 : value < 1 << 30 ? 4 : 8))
  }

  static let expected: [HTTP3Frame] = [
    .settings([
      HTTP3Setting(identifier: 1, value: 4_096), HTTP3Setting(identifier: 7, value: 16),
      HTTP3Setting(identifier: 0x21, value: 0),
    ]),
    .headers([0x00, 0x00, 0xD9]),
    .data(Array("hello".utf8), isFrameEnd: true),
    .unknown(type: 0x21),
    .data([], isFrameEnd: true),
    .goAway(4),
  ]

  @Test func parsesTheServersFramesCutAnywhere() throws {
    let bytes = try HTTP2Hex.bytes("server-frames", folder: "HTTP3")
    for cut in 0...bytes.count {
      var parser = HTTP3FrameParser()
      var frames: [HTTP3Frame] = []
      for piece in [Array(bytes[..<cut]), Array(bytes[cut...])] {
        parser.append(piece)
        while let frame = try parser.next() { frames.append(frame) }
      }
      // A DATA frame cut in two comes as two pieces: join them to compare.
      #expect(Self.joiningData(frames) == Self.expected, "cut at \(cut)")
      #expect(parser.isAtFrameBoundary)
    }
  }

  static func joiningData(_ frames: [HTTP3Frame]) -> [HTTP3Frame] {
    var joined: [HTTP3Frame] = []
    var pending: [UInt8] = []
    for frame in frames {
      guard case .data(let piece, let isFrameEnd) = frame else {
        joined.append(frame)
        continue
      }
      pending += piece
      if isFrameEnd {
        joined.append(.data(pending, isFrameEnd: true))
        pending = []
      }
    }
    return joined
  }

  @Test func writesFramesThatParseBack() throws {
    let frames: [HTTP3Frame] = [
      .settings([HTTP3Setting(identifier: 1, value: 0)]), .headers([1, 2, 3]),
      .data([4, 5], isFrameEnd: true), .goAway(8), .maxPushID(0), .cancelPush(3),
    ]
    var parser = HTTP3FrameParser()
    parser.append(frames.flatMap(\.bytes))
    var parsed: [HTTP3Frame] = []
    while let frame = try parser.next() { parsed.append(frame) }
    #expect(parsed == frames)
  }

  static func error(_ bytes: [UInt8]) -> HTTP3Error? {
    var parser = HTTP3FrameParser()
    parser.append(bytes)
    do {
      _ = try parser.next()
      return nil
    } catch {
      return error
    }
  }

  @Test func http2FramesAndSettingsAreErrors() {
    #expect(Self.error([0x06, 0x00])?.code == HTTP3Error.frameUnexpected)
    #expect(Self.error([0x04, 0x02, 0x03, 0x00])?.code == HTTP3Error.settingsError)
    #expect(Self.error([0x04, 0x04, 0x01, 0x00, 0x01, 0x00])?.code == HTTP3Error.settingsError)
  }

  @Test func aFrameTooLargeIsExcessiveLoad() {
    #expect(Self.error([0x01, 0x80, 0x20, 0x00, 0x00])?.code == HTTP3Error.excessiveLoad)
  }

  @Test func aGoAwayWithMoreThanOneIntegerIsAFrameError() {
    #expect(Self.error([0x07, 0x02, 0x04, 0x00])?.code == HTTP3Error.frameError)
  }
}
