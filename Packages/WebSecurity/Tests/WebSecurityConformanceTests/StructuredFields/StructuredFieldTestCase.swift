import Foundation

@testable import WebSecurity

/// A test record of the httpwg structured field tests, as their README describes it, with the
/// `expected` structure read into this package's types.
struct StructuredFieldTestCase {
  enum Value: Equatable {
    case dictionary(StructuredField.Dictionary)
    case item(StructuredField.Item)
    case list(StructuredField.List)

    var serialized: String? {
      switch self {
      case .dictionary(let dictionary): dictionary.serialized
      case .item(let item): item.serialized
      case .list(let list): list.serialized
      }
    }
  }

  var name: String
  var raw: [String]?
  var headerType: String
  var expected: Value?
  var mustFail: Bool
  var canFail: Bool
  var canonical: [String]?

  init(_ record: [String: Any]) throws {
    name = record["name"] as? String ?? ""
    raw = record["raw"] as? [String]
    headerType = record["header_type"] as? String ?? ""
    mustFail = record["must_fail"] as? Bool ?? false
    canFail = record["can_fail"] as? Bool ?? false
    canonical = record["canonical"] as? [String]
    if let json = record["expected"] {
      expected = try Self.value(json, headerType: headerType)
    }
  }

  /// The serialization the test expects: `canonical`, else `raw`, combined.
  var expectedSerialization: String? {
    (canonical ?? raw).map { $0.joined(separator: ", ") }
  }

  /// Parses `raw`, combined, as `header_type`.
  func parse() -> Value? {
    let fieldValue = (raw ?? []).joined(separator: ", ")
    switch headerType {
    case "dictionary":
      return StructuredField.Dictionary(parsing: fieldValue).map { .dictionary($0) }
    case "item": return StructuredField.Item(parsing: fieldValue).map { .item($0) }
    default: return StructuredField.List(parsing: fieldValue).map { .list($0) }
    }
  }

  struct FormatError: Error {}

  static func value(_ json: Any, headerType: String) throws -> Value {
    switch headerType {
    case "dictionary": return .dictionary(try dictionary(json))
    case "item": return .item(try item(json))
    default:
      guard let members = json as? [Any] else { throw FormatError() }

      return .list(StructuredField.List(try members.map(member)))
    }
  }

  static func dictionary(_ json: Any) throws -> StructuredField.Dictionary {
    guard let pairs = json as? [[Any]] else { throw FormatError() }

    return StructuredField.Dictionary(
      try pairs.map { pair in
        guard pair.count == 2, let key = pair[0] as? String else { throw FormatError() }

        return StructuredField.DictionaryMember(key: key, value: try member(pair[1]))
      })
  }

  /// An inner list is `[[items], parameters]`; an item is `[bare item, parameters]`, and a bare
  /// item is never an array.
  static func member(_ json: Any) throws -> StructuredField.Member {
    guard let pair = json as? [Any], pair.count == 2 else { throw FormatError() }

    if let items = pair[0] as? [Any] {
      return .innerList(
        StructuredField.InnerList(try items.map(item), parameters: try parameters(pair[1])))
    }
    return .item(try item(json))
  }

  static func item(_ json: Any) throws -> StructuredField.Item {
    guard let pair = json as? [Any], pair.count == 2 else { throw FormatError() }

    return StructuredField.Item(try bareItem(pair[0]), parameters: try parameters(pair[1]))
  }

  static func parameters(_ json: Any) throws -> StructuredField.Parameters {
    guard let pairs = json as? [[Any]] else { throw FormatError() }

    return StructuredField.Parameters(
      try pairs.map { pair in
        guard pair.count == 2, let key = pair[0] as? String else { throw FormatError() }

        return StructuredField.Parameter(key: key, value: try bareItem(pair[1]))
      })
  }

  static func bareItem(_ json: Any) throws -> StructuredField.BareItem {
    if let text = json as? String { return .string(text) }
    if let number = json as? NSNumber { return try bareItem(number) }
    guard let object = json as? [String: Any], let type = object["__type"] as? String else {
      throw FormatError()
    }

    switch (type, object["value"]) {
    case ("token", let value as String): return .token(value)
    case ("binary", let value as String): return .byteSequence(try Base32.decode(value))
    case ("date", let value as NSNumber): return .date(value.int64Value)
    case ("displaystring", let value as String): return .displayString(value)
    default: throw FormatError()
    }
  }

  /// JSON numbers: a boolean, an integer, or a decimal whose value is its shortest round-trip
  /// decimal digits, as the README says.
  static func bareItem(_ number: NSNumber) throws -> StructuredField.BareItem {
    switch String(cString: number.objCType) {
    case "c": return .boolean(number.boolValue)
    case "d", "f":
      guard let decimal = Decimal(string: "\(number.doubleValue)") else { throw FormatError() }

      return .decimal(decimal)
    default: return .integer(number.int64Value)
    }
  }
}

/// Base32 (RFC 4648 section 6), in which the test records carry byte sequences.
enum Base32 {
  static func decode(_ text: String) throws -> [UInt8] {
    let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567".utf8)
    var output: [UInt8] = []
    var bits: UInt32 = 0
    var bitCount = 0
    for byte in text.utf8 where byte != UInt8(ascii: "=") {
      guard let value = alphabet.firstIndex(of: byte) else {
        throw StructuredFieldTestCase.FormatError()
      }

      bits = bits << 5 | UInt32(value)
      bitCount += 5
      if bitCount >= 8 {
        bitCount -= 8
        output.append(UInt8(truncatingIfNeeded: bits >> UInt32(bitCount)))
      }
    }
    return output
  }
}
