import Foundation
import HPACK

/// A QIF file of qifs: header lists, one field a line as name, tab, value, separated by blank
/// lines, with `#` comments.
///
/// https://github.com/qpackers/qifs
enum QIF {
  static func lists(_ url: URL) throws -> [[HPACKHeaderField]] {
    let text = try String(contentsOf: url, encoding: .utf8)
    var lists: [[HPACKHeaderField]] = []
    var current: [HPACKHeaderField] = []
    for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
      if line.hasPrefix("#") { continue }
      if line.isEmpty {
        if !current.isEmpty { lists.append(current) }
        current = []
        continue
      }
      let parts = line.split(separator: "\t", maxSplits: 1, omittingEmptySubsequences: false)
      current.append(
        HPACKHeaderField(name: String(parts[0]), value: parts.count > 1 ? String(parts[1]) : ""))
    }
    if !current.isEmpty { lists.append(current) }
    return lists
  }
}

/// An encoded file of the QPACK offline interop: records of a 64-bit stream ID, a 32-bit
/// length, and that many octets, all big-endian; stream 0 is the encoder stream.
///
/// https://github.com/quicwg/base-drafts/wiki/QPACK-Offline-Interop
enum InteropFile {
  struct Record {
    var streamID: UInt64
    var data: [UInt8]
  }

  /// A Set Dynamic Table Capacity instruction (RFC 9204 section 4.3.1).
  static func setCapacity(_ capacity: Int) -> [UInt8] {
    var bytes: [UInt8] = []
    HPACKInteger.encode(capacity, prefixBits: 5, flags: 0x20, into: &bytes)
    return bytes
  }

  static func records(_ url: URL) throws -> [Record] {
    let bytes = [UInt8](try Data(contentsOf: url))
    var records: [Record] = []
    var index = 0
    while index + 12 <= bytes.count {
      let streamID = bytes[index..<index + 8].reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
      let length = Int(bytes[index + 8..<index + 12].reduce(UInt32(0)) { $0 << 8 | UInt32($1) })
      index += 12
      guard index + length <= bytes.count else { break }
      records.append(Record(streamID: streamID, data: Array(bytes[index..<index + length])))
      index += length
    }
    return records
  }
}
