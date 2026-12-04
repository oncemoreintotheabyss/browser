// How a group of properties reads and writes its part of a computed style's
// JSON object: a property that is absent has its initial value, and a
// property at its initial value is not written.

extension KeyedDecodingContainer<StyleProperty> {
  /// The property's value, or `initial` when the object does not have it.
  func value<Value: Decodable>(
    of property: StyleProperty,
    default initial: Value
  ) throws -> Value {
    try decodeIfPresent(Value.self, forKey: property) ?? initial
  }
}

extension KeyedEncodingContainer<StyleProperty> {
  /// Writes the property unless its value is `initial`.
  mutating func encode<Value: Encodable & Equatable>(
    _ value: Value,
    as property: StyleProperty,
    unless initial: Value
  ) throws {
    guard value != initial else { return }
    try encode(value, forKey: property)
  }
}
