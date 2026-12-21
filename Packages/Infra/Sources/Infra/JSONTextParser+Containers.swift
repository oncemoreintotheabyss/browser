extension JSONTextParser {
  /// Moves past a `[`. An empty list is made at once; otherwise `open` holds it, waiting for
  /// its first element, and the result is nil.
  mutating func openList<Builder: JSONValueBuilder & ~Copyable>(
    _ builder: inout Builder,
    open: inout OpenContainers<Builder>
  ) throws(JSONTextFailure) -> Builder.Value? {
    try enter(below: open.count)
    let list = builder.beginList()
    guard current == 0x5D else {
      open.push(list: list)
      return nil
    }
    position += 1
    return try end(list, &builder)
  }

  /// Moves past a `{`. An empty map is made at once; otherwise `open` holds it, waiting for
  /// its first member's value, and the result is nil.
  mutating func openMap<Builder: JSONValueBuilder & ~Copyable>(
    _ builder: inout Builder,
    open: inout OpenContainers<Builder>
  ) throws(JSONTextFailure) -> Builder.Value? {
    try enter(below: open.count)
    let map = builder.beginMap()
    guard current == 0x7D else {
      let key = try parseKey()
      open.push(map: map, key: key)
      return nil
    }
    position += 1
    return builder.endMap(map)
  }

  /// Adds a finished value to the innermost open list or map, and ends each one that closes
  /// after it. The result is the whole text's value once none is open, or nil where another
  /// element or member's value comes next.
  mutating func complete<Builder: JSONValueBuilder & ~Copyable>(
    _ value: Builder.Value,
    _ builder: inout Builder,
    open: inout OpenContainers<Builder>
  ) throws(JSONTextFailure) -> Builder.Value? {
    var value = value
    while let kind = open.innermost {
      switch kind {
      case .list:
        builder.append(value, to: &open.lists[open.lists.count - 1])
        guard try passEnd(0x5D) else { return nil }
        value = try end(open.popList(), &builder)
      case .map:
        let key = open.keys[open.keys.count - 1]
        builder.set(key, to: value, in: &open.maps[open.maps.count - 1])
        guard try passEnd(0x7D) else {
          open.keys[open.keys.count - 1] = try parseKey()
          return nil
        }
        value = builder.endMap(open.popMap())
      }
    }
    return value
  }

  /// Moves past the `[` or `{` that opens a list or map inside `depth` others.
  private mutating func enter(below depth: Int) throws(JSONTextFailure) {
    guard depth < maximumDepth else { throw failure("JSON nested too deeply") }
    position += 1
    skipWhiteSpace()
  }

  /// A member's key and the `:` after it.
  private mutating func parseKey() throws(JSONTextFailure) -> [UInt16] {
    skipWhiteSpace()
    guard current == 0x22 else { throw failure("Expected a property name") }
    let key = try parseString()
    skipWhiteSpace()
    try expect(":")
    return key
  }

  /// Moves past the `close` that ends the elements or members, returning true, or past the
  /// `,` between two of them, returning false.
  private mutating func passEnd(_ close: UInt16) throws(JSONTextFailure) -> Bool {
    skipWhiteSpace()
    guard let unit = current else { throw failure("Unexpected end of JSON input") }
    position += 1
    if unit == close { return true }
    guard unit == 0x2C else {
      throw failure(close == 0x5D ? "Expected ',' or ']'" : "Expected ',' or '}'")
    }
    return false
  }

  /// The builder's finished list, its failure reported where the list ends.
  private mutating func end<Builder: JSONValueBuilder & ~Copyable>(
    _ list: Builder.ListBuilder,
    _ builder: inout Builder
  ) throws(JSONTextFailure) -> Builder.Value {
    do {
      return try builder.endList(list)
    } catch {
      throw failure(error.message)
    }
  }
}
