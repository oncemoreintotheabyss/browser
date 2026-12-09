/// An HTTP/3 frame (RFC 9114 section 7.2). A DATA frame's payload comes in pieces as it
/// arrives, so a large body is never held whole; the others come whole. Frames of types this
/// end does not know, including the reserved ones, are ignored (section 9).
///
/// https://www.rfc-editor.org/rfc/rfc9114#section-7.2
enum HTTP3Frame: Hashable, Sendable {
  /// A piece of a DATA frame's payload; `isFrameEnd` on the last.
  case data([UInt8], isFrameEnd: Bool)
  case headers([UInt8])
  case cancelPush(UInt64)
  case settings([HTTP3Setting])
  case pushPromise(pushID: UInt64, fieldSection: [UInt8])
  case goAway(UInt64)
  case maxPushID(UInt64)
  case unknown(type: UInt64)

  enum Kind {
    static let data: UInt64 = 0x0
    static let headers: UInt64 = 0x1
    static let cancelPush: UInt64 = 0x3
    static let settings: UInt64 = 0x4
    static let pushPromise: UInt64 = 0x5
    static let goAway: UInt64 = 0x7
    static let maxPushID: UInt64 = 0xD
    /// HTTP/2's frame types that have no HTTP/3 meaning: receiving one is an error.
    static let http2Only: Set<UInt64> = [0x2, 0x6, 0x8, 0x9]
  }

  /// The frame on the wire (a DATA piece as a whole DATA frame).
  var bytes: [UInt8] {
    let (type, payload): (UInt64, [UInt8])
    switch self {
    case .data(let data, _): (type, payload) = (Kind.data, data)
    case .headers(let block): (type, payload) = (Kind.headers, block)
    case .cancelPush(let id): (type, payload) = (Kind.cancelPush, QUICVarint.encode(id))
    case .settings(let settings):
      (type, payload) = (
        Kind.settings,
        settings.flatMap { QUICVarint.encode($0.identifier) + QUICVarint.encode($0.value) }
      )
    case .pushPromise(let id, let section):
      (type, payload) = (Kind.pushPromise, QUICVarint.encode(id) + section)
    case .goAway(let id): (type, payload) = (Kind.goAway, QUICVarint.encode(id))
    case .maxPushID(let id): (type, payload) = (Kind.maxPushID, QUICVarint.encode(id))
    case .unknown(let unknownType): (type, payload) = (unknownType, [])
    }
    return QUICVarint.encode(type) + QUICVarint.encode(UInt64(payload.count)) + payload
  }
}

/// A SETTINGS parameter (RFC 9114 section 7.2.4.1, RFC 9204 section 5).
struct HTTP3Setting: Hashable, Sendable {
  var identifier: UInt64
  var value: UInt64

  static let qpackMaxTableCapacity: UInt64 = 0x1
  static let maxFieldSectionSize: UInt64 = 0x6
  static let qpackBlockedStreams: UInt64 = 0x7
  /// HTTP/2's settings that have no HTTP/3 meaning: receiving one is an error.
  static let http2Only: Set<UInt64> = [0x2, 0x3, 0x4, 0x5]
}
