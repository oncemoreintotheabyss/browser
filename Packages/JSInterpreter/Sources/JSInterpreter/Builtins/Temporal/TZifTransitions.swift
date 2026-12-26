import Foundation

/// The transition times a time zone's TZif data lists, in seconds since
/// the epoch, in order: the 64-bit ones of a version 2 or later file, or
/// the 32-bit ones of a version 1 file. Some are changes of the zone's
/// name or rules only, not of its offset.
///
/// RFC 9636, The Time Zone Information Format (TZif): <https://www.rfc-editor.org/rfc/rfc9636>
struct TZifTransitions {
  let times: [Int64]

  /// The transitions of a named zone, from Foundation's copy of its TZif
  /// data, or none when there is no data or it is malformed.
  init(zoneNamed name: String) {
    guard let zone = NSTimeZone(name: name) else {
      times = []
      return
    }
    times = Self.parse([UInt8](zone.data)) ?? []
  }

  static func parse(_ bytes: [UInt8]) -> [Int64]? {
    guard let first = Header(bytes, at: 0) else { return nil }
    guard first.version >= 2 else { return first.transitionTimes(bytes, at: 44, size: 4) }
    let secondStart = 44 + first.dataLength(timeSize: 4)
    guard let second = Header(bytes, at: secondStart) else { return nil }
    return second.transitionTimes(bytes, at: secondStart + 44, size: 8)
  }

  /// A TZif header: its version and the counts of the data block after it.
  struct Header {
    let version: Int
    let isUTCCount: Int
    let isStandardCount: Int
    let leapCount: Int
    let timeCount: Int
    let typeCount: Int
    let characterCount: Int

    init?(_ bytes: [UInt8], at start: Int) {
      guard bytes.count >= start + 44, bytes[start..<start + 4].elementsEqual(Array("TZif".utf8))
      else { return nil }
      let versionByte = bytes[start + 4]
      version = versionByte == 0 ? 1 : Int(versionByte) - Int(UInt8(ascii: "0"))
      let counts = (0..<6).map {
        Int(TZifTransitions.integer(bytes, at: start + 20 + $0 * 4, size: 4))
      }
      isUTCCount = counts[0]
      isStandardCount = counts[1]
      leapCount = counts[2]
      timeCount = counts[3]
      typeCount = counts[4]
      characterCount = counts[5]
    }

    /// The length of the data block after the header, for the size of its
    /// times.
    func dataLength(timeSize: Int) -> Int {
      timeCount * timeSize + timeCount + typeCount * 6 + characterCount
        + leapCount * (timeSize + 4) + isStandardCount + isUTCCount
    }

    func transitionTimes(_ bytes: [UInt8], at start: Int, size: Int) -> [Int64]? {
      guard bytes.count >= start + timeCount * size else { return nil }
      return (0..<timeCount).map {
        TZifTransitions.integer(bytes, at: start + $0 * size, size: size)
      }
    }
  }

  /// A signed big-endian integer of `size` bytes.
  static func integer(_ bytes: [UInt8], at start: Int, size: Int) -> Int64 {
    var value: UInt64 = 0
    for byte in bytes[start..<start + size] { value = value << 8 | UInt64(byte) }
    let unused = 64 - size * 8
    return Int64(bitPattern: value << unused) >> unused
  }
}
