/// Refuses JSON objects that have keys their type does not know.
///
/// The types here give absent keys a default, so without this check a
/// misspelled key in a hand-written fixture would be silently ignored.
enum UnknownKeys {
  /// A key that accepts any name, to list the keys an object really has.
  private struct AnyKey: CodingKey {
    var stringValue: String
    var intValue: Int? { nil }

    init?(stringValue: String) {
      self.stringValue = stringValue
    }

    init?(intValue: Int) {
      nil
    }
  }

  /// Throws when the object the decoder holds has a key `isKnown` refuses.
  static func reject(in decoder: any Decoder, unless isKnown: (String) -> Bool) throws {
    let container = try decoder.container(keyedBy: AnyKey.self)
    guard let unknown = container.allKeys.first(where: { !isKnown($0.stringValue) }) else {
      return
    }
    let context = DecodingError.Context(
      codingPath: decoder.codingPath,
      debugDescription: "unknown key \"\(unknown.stringValue)\""
    )
    throw DecodingError.dataCorrupted(context)
  }
}
