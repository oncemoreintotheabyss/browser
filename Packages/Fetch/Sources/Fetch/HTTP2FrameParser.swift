/// Reads HTTP/2 frames from the bytes a connection delivers, a piece at a time. A frame larger
/// than `maximumFrameSize` (the SETTINGS_MAX_FRAME_SIZE this end sent) and a frame whose
/// payload breaks its type's rules are errors, of the connection or of one stream as section 6
/// says.
///
/// https://www.rfc-editor.org/rfc/rfc9113#section-4
struct HTTP2FrameParser: Sendable {
  var maximumFrameSize = 16_384
  private var buffer: [UInt8] = []
  private var start = 0

  mutating func append(_ bytes: [UInt8]) {
    if start > 0, start == buffer.count {
      buffer.removeAll(keepingCapacity: true)
      start = 0
    }
    buffer += bytes
  }

  /// The next whole frame, or nil until more bytes arrive.
  mutating func next() throws(HTTP2Error) -> HTTP2Frame? {
    guard buffer.count - start >= 9 else { return nil }
    let length = Int(buffer[start]) << 16 | Int(buffer[start + 1]) << 8 | Int(buffer[start + 2])
    guard length <= maximumFrameSize else {
      throw .connection(.frameSizeError, "a frame of \(length) octets")
    }
    guard buffer.count - start >= 9 + length else { return nil }
    let type = buffer[start + 3]
    let flags = buffer[start + 4]
    let streamID = Self.uint32(buffer, at: start + 5) & 0x7FFF_FFFF
    let payload = Array(buffer[start + 9..<start + 9 + length])
    start += 9 + length
    if start > 65_536 {
      buffer.removeFirst(start)
      start = 0
    }
    guard let kind = HTTP2Frame.Kind(rawValue: type) else {
      return .unknown(type: type, streamID: streamID)
    }
    return try HTTP2FramePayload(kind: kind, flags: flags, streamID: streamID, payload: payload)
      .frame()
  }

  /// The big-endian 32-bit integer at `index`.
  static func uint32(_ bytes: [UInt8], at index: Int) -> UInt32 {
    bytes[index..<index + 4].reduce(0) { $0 << 8 | UInt32($1) }
  }
}
