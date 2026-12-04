extension Prescan {
  /// An attribute as the prescan sees it: ASCII letters lowercased in both name and value, and
  /// every other byte taken as the code point of the same value.
  struct Attribute: Equatable {
    var name = ""
    var value = ""
  }

  /// "Get an attribute": the next attribute of the tag at the position, or `nil` when the tag
  /// ends first.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#concept-get-attributes-when-sniffing
  mutating func attribute() throws(OutOfBytes) -> Attribute? {
    try advance(to: { !ASCII.isWhitespace($0) && $0 != ASCII.solidus })
    if try current() == ASCII.greaterThan { return nil }
    var attribute = Attribute()
    guard try readName(into: &attribute) else { return attribute }
    try readValue(into: &attribute)
    return attribute
  }

  /// Steps 4 to 8. Returns whether a value follows, with the position just past the `=`.
  private mutating func readName(into attribute: inout Attribute) throws(OutOfBytes) -> Bool {
    while true {
      let byte = try current()
      if byte == ASCII.equalsSign, !attribute.name.isEmpty {
        position += 1
        return true
      }
      if ASCII.isWhitespace(byte) { break }
      if byte == ASCII.solidus || byte == ASCII.greaterThan { return false }
      Self.append(byte, to: &attribute.name)
      position += 1
    }
    try advance(to: { !ASCII.isWhitespace($0) })
    guard try current() == ASCII.equalsSign else { return false }
    position += 1
    return true
  }

  /// Steps 9 to 13.
  private mutating func readValue(into attribute: inout Attribute) throws(OutOfBytes) {
    try advance(to: { !ASCII.isWhitespace($0) })
    let first = try current()
    if first == ASCII.quotationMark || first == ASCII.apostrophe {
      while true {
        position += 1
        let byte = try current()
        if byte == first {
          position += 1
          return
        }
        Self.append(byte, to: &attribute.value)
      }
    }
    if first == ASCII.greaterThan { return }
    while true {
      let byte = try current()
      if ASCII.isWhitespace(byte) || byte == ASCII.greaterThan { return }
      Self.append(byte, to: &attribute.value)
      position += 1
    }
  }

  /// Appends the code point with the byte's value, ASCII uppercase letters lowercased.
  private static func append(_ byte: UInt8, to text: inout String) {
    text.unicodeScalars.append(Unicode.Scalar(ASCII.lowercased(byte)))
  }
}
