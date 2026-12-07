/// One SETTINGS parameter: an identifier and a value. Unknown identifiers are kept and
/// ignored.
///
/// https://www.rfc-editor.org/rfc/rfc9113#section-6.5.2
struct HTTP2Setting: Hashable, Sendable {
  struct Identifier: RawRepresentable, Hashable, Sendable {
    var rawValue: UInt16

    static let headerTableSize = Self(rawValue: 0x1)
    static let enablePush = Self(rawValue: 0x2)
    static let maxConcurrentStreams = Self(rawValue: 0x3)
    static let initialWindowSize = Self(rawValue: 0x4)
    static let maxFrameSize = Self(rawValue: 0x5)
    static let maxHeaderListSize = Self(rawValue: 0x6)
  }

  var identifier: Identifier
  var value: UInt32

  init(_ identifier: Identifier, _ value: UInt32) {
    self.identifier = identifier
    self.value = value
  }
}
