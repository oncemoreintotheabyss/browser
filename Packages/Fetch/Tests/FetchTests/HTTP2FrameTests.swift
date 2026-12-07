import Testing

@testable import Fetch

/// HTTP/2 frames (RFC 9113 sections 4 and 6): parsing a recorded server's frames delivered in
/// any pieces, writing frames, and the payload rules that make a frame an error.
@Suite struct HTTP2FrameTests {
  static let serverFrames: [HTTP2Frame] = [
    .settings([
      HTTP2Setting(.maxConcurrentStreams, 100), HTTP2Setting(.initialWindowSize, 65_536),
      HTTP2Setting(HTTP2Setting.Identifier(rawValue: 0x99), 1),
    ]),
    .windowUpdate(streamID: 0, increment: 983_041),
    .settingsAcknowledgement,
    .headers(streamID: 1, fragment: [0x88], isEndStream: false, isEndHeaders: true),
    .data(streamID: 1, data: Array("hi".utf8), isEndStream: true, flowControlledLength: 6),
    .ping(opaqueData: [1, 2, 3, 4, 5, 6, 7, 8], isAcknowledgement: false),
    .unknown(type: 0xFA, streamID: 3),
    .resetStream(streamID: 3, code: .cancel),
    .goAway(lastStreamID: 1, code: .noError, debugData: Array("ok".utf8)),
  ]

  static func parse(_ bytes: [UInt8], cut: Int) throws(HTTP2Error) -> [HTTP2Frame] {
    var parser = HTTP2FrameParser()
    var frames: [HTTP2Frame] = []
    for piece in [Array(bytes[..<cut]), Array(bytes[cut...])] {
      parser.append(piece)
      while let frame = try parser.next() { frames.append(frame) }
    }
    return frames
  }

  @Test func parsesTheServersFramesCutAnywhere() throws {
    let bytes = try HTTP2Hex.bytes("server-frames")
    for cut in 0...bytes.count {
      #expect(try Self.parse(bytes, cut: cut) == Self.serverFrames, "cut at \(cut)")
    }
  }

  @Test func writesFramesThatParseBack() throws {
    let frames: [HTTP2Frame] = [
      .settings([HTTP2Setting(.enablePush, 0), HTTP2Setting(.initialWindowSize, 1 << 20)]),
      .settingsAcknowledgement,
      .headers(streamID: 1, fragment: [0x82, 0x87], isEndStream: true, isEndHeaders: false),
      .continuation(streamID: 1, fragment: [0x84], isEndHeaders: true),
      .data(streamID: 3, data: [1, 2, 3], isEndStream: false, flowControlledLength: 3),
      .windowUpdate(streamID: 3, increment: 1_000),
      .resetStream(streamID: 5, code: .refusedStream),
      .ping(opaqueData: [8, 7, 6, 5, 4, 3, 2, 1], isAcknowledgement: true),
      .goAway(lastStreamID: 0, code: .protocolError, debugData: []),
      .priority(streamID: 7),
    ]
    let bytes = frames.flatMap(\.bytes)
    #expect(try Self.parse(bytes, cut: 0) == frames)
  }

  static func error(_ hex: [UInt8]) -> HTTP2Error? {
    var parser = HTTP2FrameParser()
    parser.append(hex)
    do {
      _ = try parser.next()
      return nil
    } catch {
      return error
    }
  }

  @Test func aFrameTooLargeIsAConnectionError() {
    #expect(
      Self.error([0x00, 0x40, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01])?.code == .frameSizeError)
  }

  @Test func framesOnTheWrongStreamAreConnectionErrors() {
    let dataOnStreamZero: [UInt8] = [0, 0, 0, 0x0, 0, 0, 0, 0, 0]
    let settingsOnAStream: [UInt8] = [0, 0, 0, 0x4, 0, 0, 0, 0, 1]
    let pingOnAStream: [UInt8] = [0, 0, 8, 0x6, 0, 0, 0, 0, 1] + Array(repeating: 0, count: 8)
    for bytes in [dataOnStreamZero, settingsOnAStream, pingOnAStream] {
      let error = Self.error(bytes)
      #expect(error?.code == .protocolError)
      #expect(error?.streamID == nil)
    }
  }

  @Test func payloadsOfTheWrongSizeAreFrameSizeErrors() {
    let settingsOfFive: [UInt8] = [0, 0, 5, 0x4, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0]
    let ackWithPayload: [UInt8] = [0, 0, 6, 0x4, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0]
    let pingOfFour: [UInt8] = [0, 0, 4, 0x6, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    for bytes in [settingsOfFive, ackWithPayload, pingOfFour] {
      #expect(Self.error(bytes)?.code == .frameSizeError)
    }
    let priorityOfFour: [UInt8] = [0, 0, 4, 0x2, 0, 0, 0, 0, 1, 0, 0, 0, 0]
    #expect(
      Self.error(priorityOfFour) == .stream(1, .frameSizeError, "a PRIORITY frame of 4 octets"))
  }

  @Test func paddingAsLongAsTheFrameIsAProtocolError() {
    let data: [UInt8] = [0, 0, 2, 0x0, 0x8, 0, 0, 0, 1, 2, 0]
    #expect(Self.error(data)?.code == .protocolError)
  }

  @Test func aZeroWindowUpdateIsAnErrorOfItsStream() {
    #expect(Self.error([0, 0, 4, 0x8, 0, 0, 0, 0, 0, 0, 0, 0, 0])?.streamID == nil)
    #expect(Self.error([0, 0, 4, 0x8, 0, 0, 0, 0, 3, 0, 0, 0, 0])?.streamID == 3)
  }
}
