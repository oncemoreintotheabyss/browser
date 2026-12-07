/// An HTTP/3 error code (RFC 9114 section 8.1) and why: of the whole connection, or of one
/// request stream.
///
/// https://www.rfc-editor.org/rfc/rfc9114#section-8.1
struct HTTP3Error: Error, Hashable, Sendable {
  var code: UInt64
  var message: String
  var isConnectionError: Bool

  static let noError: UInt64 = 0x100
  static let generalProtocolError: UInt64 = 0x101
  static let internalError: UInt64 = 0x102
  static let streamCreationError: UInt64 = 0x103
  static let closedCriticalStream: UInt64 = 0x104
  static let frameUnexpected: UInt64 = 0x105
  static let frameError: UInt64 = 0x106
  static let excessiveLoad: UInt64 = 0x107
  static let idError: UInt64 = 0x108
  static let settingsError: UInt64 = 0x109
  static let missingSettings: UInt64 = 0x10A
  static let requestRejected: UInt64 = 0x10B
  static let requestCancelled: UInt64 = 0x10C
  static let requestIncomplete: UInt64 = 0x10D
  static let messageError: UInt64 = 0x10E

  static func connection(_ code: UInt64, _ message: String) -> Self {
    Self(code: code, message: message, isConnectionError: true)
  }

  static func stream(_ code: UInt64, _ message: String) -> Self {
    Self(code: code, message: message, isConnectionError: false)
  }
}
