extension HTTP2Frame {
  /// The frame on the wire: the nine-octet header (length, type, flags, stream identifier)
  /// and the payload, without padding.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9113#section-4.1
  var bytes: [UInt8] {
    let parts = parts
    var output: [UInt8] = []
    output.reserveCapacity(9 + parts.payload.count)
    output += Self.uint24(parts.payload.count) + [parts.kind, parts.flags]
    output += Self.uint32(parts.streamID) + parts.payload
    return output
  }

  /// A frame's header fields and payload.
  private struct Parts {
    var kind: UInt8
    var flags: UInt8
    var streamID: UInt32
    var payload: [UInt8]

    init(_ kind: UInt8, _ flags: UInt8, _ streamID: UInt32, _ payload: [UInt8]) {
      self.kind = kind
      self.flags = flags
      self.streamID = streamID
      self.payload = payload
    }
  }

  private var parts: Parts {
    switch self {
    case .data(let streamID, let data, let isEndStream, _):
      Parts(Kind.data.rawValue, isEndStream ? Flag.endStream : 0, streamID, data)
    case .headers(let streamID, let fragment, let isEndStream, let isEndHeaders):
      Parts(
        Kind.headers.rawValue,
        (isEndStream ? Flag.endStream : 0) | (isEndHeaders ? Flag.endHeaders : 0), streamID,
        fragment
      )
    case .priority(let streamID):
      Parts(Kind.priority.rawValue, 0, streamID, [0, 0, 0, 0, 15])
    case .resetStream(let streamID, let code):
      Parts(Kind.resetStream.rawValue, 0, streamID, Self.uint32(code.rawValue))
    case .settings(let settings):
      Parts(
        Kind.settings.rawValue, 0, 0,
        settings.flatMap { Self.uint16($0.identifier.rawValue) + Self.uint32($0.value) }
      )
    case .settingsAcknowledgement:
      Parts(Kind.settings.rawValue, Flag.acknowledgement, 0, [])
    case .pushPromise(let streamID, let promised, let fragment, let isEndHeaders):
      Parts(
        Kind.pushPromise.rawValue, isEndHeaders ? Flag.endHeaders : 0, streamID,
        Self.uint32(promised) + fragment
      )
    case .ping(let opaqueData, let isAcknowledgement):
      Parts(Kind.ping.rawValue, isAcknowledgement ? Flag.acknowledgement : 0, 0, opaqueData)
    case .goAway(let lastStreamID, let code, let debugData):
      Parts(
        Kind.goAway.rawValue, 0, 0,
        Self.uint32(lastStreamID) + Self.uint32(code.rawValue) + debugData
      )
    case .windowUpdate(let streamID, let increment):
      Parts(Kind.windowUpdate.rawValue, 0, streamID, Self.uint32(increment))
    case .continuation(let streamID, let fragment, let isEndHeaders):
      Parts(Kind.continuation.rawValue, isEndHeaders ? Flag.endHeaders : 0, streamID, fragment)
    case .unknown(let type, let streamID):
      Parts(type, 0, streamID, [])
    }
  }

  static func uint16(_ value: UInt16) -> [UInt8] {
    [UInt8(value >> 8), UInt8(truncatingIfNeeded: value)]
  }

  static func uint24(_ value: Int) -> [UInt8] {
    [
      UInt8(truncatingIfNeeded: value >> 16), UInt8(truncatingIfNeeded: value >> 8),
      UInt8(truncatingIfNeeded: value),
    ]
  }

  static func uint32(_ value: UInt32) -> [UInt8] {
    [
      UInt8(truncatingIfNeeded: value >> 24), UInt8(truncatingIfNeeded: value >> 16),
      UInt8(truncatingIfNeeded: value >> 8), UInt8(truncatingIfNeeded: value),
    ]
  }
}
