extension InfraValue {
  /// Deeper nesting of lists and maps than this fails to parse rather than overflow the stack.
  static let maximumJSONDepth = 512

  /// "Parse a JSON string to an Infra value": the value `string` holds as JSON text, or nil
  /// where `JSON.parse` would throw a SyntaxError. A map's array-index keys come first, from
  /// lowest to highest, as `JSON.parse` orders an object's properties.
  ///
  /// For "parse JSON bytes to an Infra value", UTF-8 decode the bytes with TextEncoding's
  /// `Encoding.utf8Decode(_:)` first.
  ///
  /// https://infra.spec.whatwg.org/#parse-a-json-string-to-an-infra-value
  public static func parseJSONString(_ string: String) -> InfraValue? {
    var builder = InfraValueBuilder()
    return try? builder.parseJSONText(string.utf16, maximumDepth: maximumJSONDepth)
  }
}

/// Builds Infra values from JSON text. A string becomes a `String`, so a lone surrogate
/// becomes U+FFFD. A key that comes again replaces the earlier value where it stands, and
/// array indices come first, as `JSON.parse` leaves an object's properties.
struct InfraValueBuilder: JSONValueBuilder {
  /// A map's entries so far, and where each key's entry is.
  struct MapBuilder {
    var entries: [InfraValue.OrderedMap.Entry] = []
    var indexOfKey: [[UInt8]: Int] = [:]
  }

  func makeBoolean(_ boolean: Bool, source: Range<Int>) -> InfraValue {
    .boolean(boolean)
  }

  func makeNull(source: Range<Int>) -> InfraValue {
    .null
  }

  func makeNumber(_ number: Double, source: Range<Int>) -> InfraValue {
    .number(number)
  }

  func makeString(_ units: [UInt16], source: Range<Int>) -> InfraValue {
    .string(String(decoding: units, as: UTF16.self))
  }

  func beginList() -> [InfraValue] {
    []
  }

  func append(_ element: InfraValue, to list: inout [InfraValue]) {
    list.append(element)
  }

  func endList(_ list: [InfraValue]) -> InfraValue {
    .list(list)
  }

  func beginMap() -> MapBuilder {
    MapBuilder()
  }

  func set(_ key: [UInt16], to value: InfraValue, in map: inout MapBuilder) {
    // Keys match once they are strings, where two lone surrogates are both U+FFFD.
    let string = String(decoding: key, as: UTF16.self)
    let codePoints = Array(string.utf8)
    if let index = map.indexOfKey[codePoints] {
      map.entries[index].value = value
    } else {
      map.indexOfKey[codePoints] = map.entries.count
      map.entries.append(InfraValue.OrderedMap.Entry(key: string, value: value))
    }
  }

  func endMap(_ map: MapBuilder) -> InfraValue {
    let orderedMap = InfraValue.OrderedMap(uniqueEntries: map.entries)
    return .orderedMap(InfraValue.OrderedMap(uniqueEntries: orderedMap.entriesInPropertyOrder))
  }
}
