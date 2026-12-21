/// The lists and maps the parser has begun and not yet ended, innermost last, and for each
/// map, the key whose value comes next.
///
/// Lists and maps sit on stacks of their own and are added to where they stand, so that the
/// stack holds the only copy of each: taking one off to add to it and putting it back would
/// leave two owners for a moment, and adding would copy it, making a long list take time that
/// grows with the square of its length.
struct OpenContainers<Builder: JSONValueBuilder & ~Copyable> {
  enum Kind {
    case list
    case map
  }

  private var kinds: [Kind] = []
  var lists: [Builder.ListBuilder] = []
  var maps: [Builder.MapBuilder] = []
  /// The key whose value comes next, for each open map.
  var keys: [[UInt16]] = []

  /// How many lists and maps are open.
  var count: Int { kinds.count }

  /// Whether the innermost open container is a list or a map; nil when none is open.
  var innermost: Kind? { kinds.last }

  mutating func push(list: Builder.ListBuilder) {
    kinds.append(.list)
    lists.append(list)
  }

  mutating func push(map: Builder.MapBuilder, key: [UInt16]) {
    kinds.append(.map)
    maps.append(map)
    keys.append(key)
  }

  /// Takes off the innermost container, a list.
  mutating func popList() -> Builder.ListBuilder {
    kinds.removeLast()
    return lists.removeLast()
  }

  /// Takes off the innermost container, a map, with its key.
  mutating func popMap() -> Builder.MapBuilder {
    kinds.removeLast()
    keys.removeLast()
    return maps.removeLast()
  }
}
