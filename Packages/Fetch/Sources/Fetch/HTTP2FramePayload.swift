/// One frame's header fields and payload, checked against its type's rules (section 6) and
/// turned into an `HTTP2Frame`.
///
/// https://www.rfc-editor.org/rfc/rfc9113#section-6
struct HTTP2FramePayload {
  var kind: HTTP2Frame.Kind
  var flags: UInt8
  var streamID: UInt32
  var payload: [UInt8]

  func frame() throws(HTTP2Error) -> HTTP2Frame {
    switch kind {
    case .data: return try data()
    case .headers: return try headers()
    case .priority: return try priority()
    case .resetStream: return try resetStream()
    case .settings: return try settings()
    case .pushPromise: return try pushPromise()
    case .ping: return try ping()
    case .goAway: return try goAway()
    case .windowUpdate: return try windowUpdate()
    case .continuation: return try continuation()
    }
  }

  private func has(_ flag: UInt8) -> Bool { flags & flag != 0 }

  private func requireStream() throws(HTTP2Error) {
    guard streamID != 0 else { throw .connection(.protocolError, "a \(kind) frame on stream 0") }
  }

  private func requireConnection() throws(HTTP2Error) {
    guard streamID == 0 else { throw .connection(.protocolError, "a \(kind) frame on a stream") }
  }

  /// The payload without its padding (section 6.1): a length octet, then the padding at the end.
  private func unpadded() throws(HTTP2Error) -> ArraySlice<UInt8> {
    guard has(HTTP2Frame.Flag.padded) else { return payload[...] }
    guard let padLength = payload.first.map(Int.init), padLength < payload.count else {
      throw .connection(.protocolError, "padding as long as the \(kind) frame")
    }
    return payload[1..<payload.count - padLength]
  }

  private func data() throws(HTTP2Error) -> HTTP2Frame {
    try requireStream()
    return .data(
      streamID: streamID,
      data: Array(try unpadded()),
      isEndStream: has(HTTP2Frame.Flag.endStream),
      flowControlledLength: payload.count
    )
  }

  private func headers() throws(HTTP2Error) -> HTTP2Frame {
    try requireStream()
    var fragment = try unpadded()
    if has(HTTP2Frame.Flag.priority) {
      guard fragment.count >= 5 else { throw .connection(.frameSizeError, "a short HEADERS frame") }
      fragment = fragment.dropFirst(5)
    }
    return .headers(
      streamID: streamID,
      fragment: Array(fragment),
      isEndStream: has(HTTP2Frame.Flag.endStream),
      isEndHeaders: has(HTTP2Frame.Flag.endHeaders)
    )
  }

  private func priority() throws(HTTP2Error) -> HTTP2Frame {
    try requireStream()
    guard payload.count == 5 else {
      throw .stream(streamID, .frameSizeError, "a PRIORITY frame of \(payload.count) octets")
    }
    return .priority(streamID: streamID)
  }

  private func resetStream() throws(HTTP2Error) -> HTTP2Frame {
    try requireStream()
    guard payload.count == 4 else {
      throw .connection(.frameSizeError, "an RST_STREAM frame of \(payload.count) octets")
    }
    return .resetStream(
      streamID: streamID, code: HTTP2ErrorCode(rawValue: HTTP2FrameParser.uint32(payload, at: 0)))
  }

  private func settings() throws(HTTP2Error) -> HTTP2Frame {
    try requireConnection()
    if has(HTTP2Frame.Flag.acknowledgement) {
      guard payload.isEmpty else {
        throw .connection(.frameSizeError, "a SETTINGS acknowledgement with a payload")
      }
      return .settingsAcknowledgement
    }
    guard payload.count % 6 == 0 else {
      throw .connection(.frameSizeError, "a SETTINGS frame of \(payload.count) octets")
    }
    let settings = stride(from: 0, to: payload.count, by: 6).map { offset in
      HTTP2Setting(
        HTTP2Setting.Identifier(
          rawValue: UInt16(payload[offset]) << 8 | UInt16(payload[offset + 1])),
        HTTP2FrameParser.uint32(payload, at: offset + 2)
      )
    }
    return .settings(settings)
  }

  private func pushPromise() throws(HTTP2Error) -> HTTP2Frame {
    try requireStream()
    let rest = try unpadded()
    guard rest.count >= 4 else { throw .connection(.frameSizeError, "a short PUSH_PROMISE frame") }
    let promised = HTTP2FrameParser.uint32(Array(rest.prefix(4)), at: 0) & 0x7FFF_FFFF
    return .pushPromise(
      streamID: streamID, promisedStreamID: promised, fragment: Array(rest.dropFirst(4)),
      isEndHeaders: has(HTTP2Frame.Flag.endHeaders))
  }

  private func ping() throws(HTTP2Error) -> HTTP2Frame {
    try requireConnection()
    guard payload.count == 8 else {
      throw .connection(.frameSizeError, "a PING frame of \(payload.count) octets")
    }
    return .ping(opaqueData: payload, isAcknowledgement: has(HTTP2Frame.Flag.acknowledgement))
  }

  private func goAway() throws(HTTP2Error) -> HTTP2Frame {
    try requireConnection()
    guard payload.count >= 8 else { throw .connection(.frameSizeError, "a short GOAWAY frame") }
    return .goAway(
      lastStreamID: HTTP2FrameParser.uint32(payload, at: 0) & 0x7FFF_FFFF,
      code: HTTP2ErrorCode(rawValue: HTTP2FrameParser.uint32(payload, at: 4)),
      debugData: Array(payload.dropFirst(8)))
  }

  private func windowUpdate() throws(HTTP2Error) -> HTTP2Frame {
    guard payload.count == 4 else {
      throw .connection(.frameSizeError, "a WINDOW_UPDATE frame of \(payload.count) octets")
    }
    let increment = HTTP2FrameParser.uint32(payload, at: 0) & 0x7FFF_FFFF
    guard increment > 0 else {
      let message = "a WINDOW_UPDATE of 0"
      throw streamID == 0
        ? .connection(.protocolError, message) : .stream(streamID, .protocolError, message)
    }
    return .windowUpdate(streamID: streamID, increment: increment)
  }

  private func continuation() throws(HTTP2Error) -> HTTP2Frame {
    try requireStream()
    return .continuation(
      streamID: streamID, fragment: payload, isEndHeaders: has(HTTP2Frame.Flag.endHeaders))
  }
}
