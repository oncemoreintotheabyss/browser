/// Reads HTTP/3 frames from one stream's bytes as they arrive (RFC 9114 section 7.1): a
/// DATA frame's payload is handed on piece by piece; any other frame once it is whole, up to
/// `maximumFrameSize`, past which it is H3_EXCESSIVE_LOAD.
///
/// https://www.rfc-editor.org/rfc/rfc9114#section-7.1
struct HTTP3FrameParser: Sendable {
  var maximumFrameSize = 1 << 20
  private var buffer: [UInt8] = []
  /// Octets of a DATA frame's payload still to come, while inside one.
  private var dataRemaining: Int?

  mutating func append(_ bytes: [UInt8]) {
    buffer += bytes
  }

  /// Whether the stream may end here: not inside a frame.
  var isAtFrameBoundary: Bool { buffer.isEmpty && dataRemaining == nil }

  /// The next frame, or piece of a DATA frame, or nil until more bytes arrive.
  mutating func next() throws(HTTP3Error) -> HTTP3Frame? {
    if let remaining = dataRemaining {
      guard !buffer.isEmpty else { return nil }
      let count = min(remaining, buffer.count)
      let piece = Array(buffer.prefix(count))
      buffer.removeFirst(count)
      dataRemaining = remaining == count ? nil : remaining - count
      return .data(piece, isFrameEnd: remaining == count)
    }
    var index = 0
    guard let type = QUICVarint.decode(buffer, at: &index),
      let length = QUICVarint.decode(buffer, at: &index)
    else { return nil }
    if type == HTTP3Frame.Kind.data {
      buffer.removeFirst(index)
      guard length > 0 else { return .data([], isFrameEnd: true) }
      dataRemaining = Int(clamping: length)
      return try next()
    }
    guard length <= UInt64(maximumFrameSize) else {
      throw .connection(HTTP3Error.excessiveLoad, "a frame of \(length) octets")
    }
    guard buffer.count - index >= Int(length) else { return nil }
    let payload = Array(buffer[index..<index + Int(length)])
    buffer.removeFirst(index + Int(length))
    return try Self.frame(type: type, payload: payload)
  }

  /// https://www.rfc-editor.org/rfc/rfc9114#section-7.2
  static func frame(type: UInt64, payload: [UInt8]) throws(HTTP3Error) -> HTTP3Frame {
    switch type {
    case HTTP3Frame.Kind.headers: return .headers(payload)
    case HTTP3Frame.Kind.settings: return .settings(try settings(payload))
    case HTTP3Frame.Kind.cancelPush: return .cancelPush(try single(payload))
    case HTTP3Frame.Kind.goAway: return .goAway(try single(payload))
    case HTTP3Frame.Kind.maxPushID: return .maxPushID(try single(payload))
    case HTTP3Frame.Kind.pushPromise:
      var index = 0
      guard let id = QUICVarint.decode(payload, at: &index) else {
        throw .connection(HTTP3Error.frameError, "a PUSH_PROMISE without a push ID")
      }
      return .pushPromise(pushID: id, fieldSection: Array(payload[index...]))
    case let type where HTTP3Frame.Kind.http2Only.contains(type):
      throw .connection(
        HTTP3Error.frameUnexpected, "an HTTP/2 frame type, 0x\(String(type, radix: 16))")
    default:
      return .unknown(type: type)
    }
  }

  /// A payload of exactly one integer.
  private static func single(_ payload: [UInt8]) throws(HTTP3Error) -> UInt64 {
    var index = 0
    guard let value = QUICVarint.decode(payload, at: &index), index == payload.count else {
      throw .connection(HTTP3Error.frameError, "a frame that is not one integer")
    }
    return value
  }

  /// https://www.rfc-editor.org/rfc/rfc9114#section-7.2.4
  private static func settings(_ payload: [UInt8]) throws(HTTP3Error) -> [HTTP3Setting] {
    var index = 0
    var settings: [HTTP3Setting] = []
    while index < payload.count {
      guard let identifier = QUICVarint.decode(payload, at: &index),
        let value = QUICVarint.decode(payload, at: &index)
      else { throw .connection(HTTP3Error.frameError, "a SETTINGS frame cut short") }
      guard !HTTP3Setting.http2Only.contains(identifier),
        !settings.contains(where: { $0.identifier == identifier })
      else {
        throw .connection(HTTP3Error.settingsError, "setting 0x\(String(identifier, radix: 16))")
      }
      settings.append(HTTP3Setting(identifier: identifier, value: value))
    }
    return settings
  }
}
