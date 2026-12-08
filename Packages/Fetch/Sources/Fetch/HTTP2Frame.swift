/// An HTTP/2 frame (RFC 9113 section 6), parsed: padding removed, the PRIORITY fields of a
/// HEADERS frame dropped (priority signaling is deprecated, section 5.3.2), and the reserved
/// bit of every stream identifier cleared.
///
/// https://www.rfc-editor.org/rfc/rfc9113#section-4
enum HTTP2Frame: Hashable, Sendable {
  case data(streamID: UInt32, data: [UInt8], isEndStream: Bool, flowControlledLength: Int)
  case headers(streamID: UInt32, fragment: [UInt8], isEndStream: Bool, isEndHeaders: Bool)
  case priority(streamID: UInt32)
  case resetStream(streamID: UInt32, code: HTTP2ErrorCode)
  case settings([HTTP2Setting])
  case settingsAcknowledgement
  case pushPromise(
    streamID: UInt32, promisedStreamID: UInt32, fragment: [UInt8], isEndHeaders: Bool)
  case ping(opaqueData: [UInt8], isAcknowledgement: Bool)
  case goAway(lastStreamID: UInt32, code: HTTP2ErrorCode, debugData: [UInt8])
  case windowUpdate(streamID: UInt32, increment: UInt32)
  case continuation(streamID: UInt32, fragment: [UInt8], isEndHeaders: Bool)
  /// A frame of a type this end does not know, which it must ignore (section 4.1).
  case unknown(type: UInt8, streamID: UInt32)

  /// The frame types (section 6).
  enum Kind: UInt8 {
    case data = 0x0
    case headers = 0x1
    case priority = 0x2
    case resetStream = 0x3
    case settings = 0x4
    case pushPromise = 0x5
    case ping = 0x6
    case goAway = 0x7
    case windowUpdate = 0x8
    case continuation = 0x9
  }

  /// The flags (section 6).
  enum Flag {
    static let endStream: UInt8 = 0x1
    static let acknowledgement: UInt8 = 0x1
    static let endHeaders: UInt8 = 0x4
    static let padded: UInt8 = 0x8
    static let priority: UInt8 = 0x20
  }

  /// The client connection preface, sent before the client's first SETTINGS (section 3.4).
  static let clientPreface = Array("PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n".utf8)
}
