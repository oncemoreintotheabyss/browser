/// Values whose JSON form is a two-element array: horizontal, vertical.
enum PairCoding {
  static func decode<Value: Decodable>(
    _ type: Value.Type,
    from decoder: any Decoder
  ) throws -> (first: Value, second: Value) {
    let container = try decoder.singleValueContainer()
    let values = try container.decode([Value].self)
    guard values.count == 2 else {
      throw DecodingError.dataCorruptedError(
        in: container, debugDescription: "expected two values, horizontal and vertical")
    }
    return (values[0], values[1])
  }

  static func encode<Value: Encodable>(
    _ first: Value,
    _ second: Value,
    to encoder: any Encoder
  ) throws {
    var container = encoder.singleValueContainer()
    try container.encode([first, second])
  }
}
