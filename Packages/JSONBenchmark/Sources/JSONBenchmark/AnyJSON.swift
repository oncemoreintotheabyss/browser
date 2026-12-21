/// Any JSON value as a `Codable` type, so that `JSONDecoder` and `JSONEncoder` can read and
/// write a document with no schema. Object members come in the order the decoder lists them,
/// which need not be the text's.
public enum AnyJSON: Codable, Equatable {
  case array([AnyJSON])
  case boolean(Bool)
  case null
  case number(Double)
  case object([Member])
  case string(String)

  /// One member of an object.
  public struct Member: Equatable {
    public var key: String
    public var value: AnyJSON
  }

  private struct Key: CodingKey {
    var stringValue: String
    var intValue: Int? { nil }

    init(stringValue: String) {
      self.stringValue = stringValue
    }

    init?(intValue: Int) {
      nil
    }
  }

  public init(from decoder: any Decoder) throws {
    if let container = try? decoder.container(keyedBy: Key.self) {
      self = .object(
        try container.allKeys.map { key in
          Member(key: key.stringValue, value: try container.decode(AnyJSON.self, forKey: key))
        })
      return
    }
    if var container = try? decoder.unkeyedContainer() {
      var elements: [AnyJSON] = []
      while !container.isAtEnd {
        elements.append(try container.decode(AnyJSON.self))
      }
      self = .array(elements)
      return
    }
    self = try Self.scalar(from: decoder.singleValueContainer())
  }

  private static func scalar(from container: any SingleValueDecodingContainer) throws -> AnyJSON {
    if container.decodeNil() { return .null }
    if let boolean = try? container.decode(Bool.self) { return .boolean(boolean) }
    if let number = try? container.decode(Double.self) { return .number(number) }
    return .string(try container.decode(String.self))
  }

  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .array(let elements):
      var container = encoder.unkeyedContainer()
      for element in elements {
        try container.encode(element)
      }
    case .boolean(let boolean):
      var container = encoder.singleValueContainer()
      try container.encode(boolean)
    case .null:
      var container = encoder.singleValueContainer()
      try container.encodeNil()
    case .number(let number):
      var container = encoder.singleValueContainer()
      try container.encode(number)
    case .object(let members):
      var container = encoder.container(keyedBy: Key.self)
      for member in members {
        try container.encode(member.value, forKey: Key(stringValue: member.key))
      }
    case .string(let string):
      var container = encoder.singleValueContainer()
      try container.encode(string)
    }
  }
}
