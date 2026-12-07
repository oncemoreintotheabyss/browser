/// An HTTP/2 error code, carried in RST_STREAM and GOAWAY. Unknown codes are kept: they must
/// not be treated as anything special.
///
/// https://www.rfc-editor.org/rfc/rfc9113#section-7
struct HTTP2ErrorCode: RawRepresentable, Hashable, Sendable, CustomStringConvertible {
  var rawValue: UInt32

  static let noError = Self(rawValue: 0x0)
  static let protocolError = Self(rawValue: 0x1)
  static let internalError = Self(rawValue: 0x2)
  static let flowControlError = Self(rawValue: 0x3)
  static let settingsTimeout = Self(rawValue: 0x4)
  static let streamClosed = Self(rawValue: 0x5)
  static let frameSizeError = Self(rawValue: 0x6)
  static let refusedStream = Self(rawValue: 0x7)
  static let cancel = Self(rawValue: 0x8)
  static let compressionError = Self(rawValue: 0x9)
  static let connectError = Self(rawValue: 0xA)
  static let enhanceYourCalm = Self(rawValue: 0xB)
  static let inadequateSecurity = Self(rawValue: 0xC)
  static let http11Required = Self(rawValue: 0xD)

  var description: String {
    let names = [
      "NO_ERROR", "PROTOCOL_ERROR", "INTERNAL_ERROR", "FLOW_CONTROL_ERROR", "SETTINGS_TIMEOUT",
      "STREAM_CLOSED", "FRAME_SIZE_ERROR", "REFUSED_STREAM", "CANCEL", "COMPRESSION_ERROR",
      "CONNECT_ERROR", "ENHANCE_YOUR_CALM", "INADEQUATE_SECURITY", "HTTP_1_1_REQUIRED",
    ]
    return rawValue < names.count ? names[Int(rawValue)] : "0x\(String(rawValue, radix: 16))"
  }
}

/// An HTTP/2 error: of the whole connection (`streamID` nil, answered with GOAWAY) or of one
/// stream (answered with RST_STREAM).
///
/// https://www.rfc-editor.org/rfc/rfc9113#section-5.4
struct HTTP2Error: Error, Hashable, Sendable {
  var code: HTTP2ErrorCode
  var streamID: UInt32?
  var message: String

  static func connection(_ code: HTTP2ErrorCode, _ message: String) -> Self {
    Self(code: code, streamID: nil, message: message)
  }

  static func stream(_ streamID: UInt32, _ code: HTTP2ErrorCode, _ message: String) -> Self {
    Self(code: code, streamID: streamID, message: message)
  }
}
