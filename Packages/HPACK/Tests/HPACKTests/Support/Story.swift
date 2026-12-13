import ConformanceRunner
import Foundation
import HPACK

/// One story of hpack-test-case: header blocks one encoder wrote in order, for one decoder.
///
/// https://github.com/http2jp/hpack-test-case
struct Story: Decodable {
  var name = ""
  var cases: [StoryCase]

  enum CodingKeys: String, CodingKey {
    case cases, name
  }

  init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
    cases = try container.decode([StoryCase].self, forKey: .cases).enumerated().map {
      offset, item in
      var item = item
      item.seqno = offset
      return item
    }
  }

  init(contentsOf url: URL) throws {
    self = try JSONDecoder().decode(Story.self, from: Data(contentsOf: url))
  }

  /// Decodes every case in order with one decoder: whether each block decodes to its list.
  func decodedOutcomes() -> [Outcome] {
    var decoder = HPACKDecoder()
    return cases.map { item in
      if let size = item.headerTableSize { decoder.maximumTableSizeLimit = size }
      guard let wire = item.wireBytes else {
        return .fail(expected: "a wire of hex digits", actual: item.wire ?? "none")
      }
      do {
        return .comparing(expected: item.fields, actual: try decoder.decode(wire))
      } catch {
        return .fail(expected: "\(item.fields)", actual: "\(error)")
      }
    }
  }
}

/// One header block of a story, and the header list it holds.
struct StoryCase: Decodable {
  /// The case's position in its story (raw-data has no `seqno`).
  var seqno = 0
  var headerTableSize: Int?
  var wire: String?
  var headers: [[String: String]]

  enum CodingKeys: String, CodingKey {
    case headerTableSize = "header_table_size"
    case headers, wire
  }

  /// The header list, in order.
  var fields: [HPACKHeaderField] {
    headers.flatMap { $0.map { HPACKHeaderField(name: $0.key, value: $0.value) } }
  }

  /// The wire as octets, from its hex digits.
  var wireBytes: [UInt8]? {
    guard let wire else { return nil }
    let digits = Array(wire.utf8)
    var bytes: [UInt8] = []
    bytes.reserveCapacity(digits.count / 2)
    for offset in stride(from: 0, to: digits.count - 1, by: 2) {
      guard let high = Self.nibble(digits[offset]), let low = Self.nibble(digits[offset + 1])
      else { return nil }
      bytes.append(high << 4 | low)
    }
    return bytes
  }

  private static func nibble(_ digit: UInt8) -> UInt8? {
    switch digit {
    case UInt8(ascii: "0")...UInt8(ascii: "9"): digit - UInt8(ascii: "0")
    case UInt8(ascii: "a")...UInt8(ascii: "f"): digit - UInt8(ascii: "a") + 10
    case UInt8(ascii: "A")...UInt8(ascii: "F"): digit - UInt8(ascii: "A") + 10
    default: nil
    }
  }
}
