/// Where a property lives in an object of some shape: its attributes and its
/// first slot. An accessor uses two slots, getter then setter.
struct ShapeEntry: Equatable {
  var attributes: PropertyAttributes
  var slot: Int
}

/// An immutable description of an object's named properties, shared by every
/// object that got the same properties with the same attributes in the same
/// order. Shapes form a transition tree: adding a property to an object of
/// one shape always leads to the same next shape.
///
/// Each shape keeps its keys in creation order with their entries alongside,
/// copied from its parent when made, so listing keys is one array. A small
/// shape is searched linearly, comparing one word per key; a larger one also
/// has a table from key to position. Objects have at most
/// `ShapeTree.maximumProperties` named properties before they go to
/// dictionary mode, which bounds the copying.
///
/// An inline cache validates against a shape by comparing shape numbers: two
/// objects with the same shape number have every named property in the same
/// slot with the same attributes.
struct Shape {
  /// Shapes with at most this many keys are searched without hashing.
  static let linearSearchLimit = 8

  var keys: [PropertyKey] = []
  var entries: [ShapeEntry] = []
  /// Positions in `keys`, kept only past `linearSearchLimit` keys.
  var positions: [PropertyKey: Int] = [:]
  var slotCount = 0
  /// The first transition made from this shape, which is usually the only
  /// one, checked before `transitions` to save a hash.
  var firstTransition: Transition?
  var firstTransitionTarget: UInt32 = 0
  var transitions: [Transition: UInt32] = [:]

  struct Transition: Hashable {
    var key: PropertyKey
    var attributes: PropertyAttributes
  }

  func position(of key: PropertyKey) -> Int? {
    if keys.count > Self.linearSearchLimit { return positions[key] }
    return keys.firstIndex(of: key)
  }

  func target(of transition: Transition) -> UInt32? {
    if firstTransition == transition { return firstTransitionTarget }
    return transitions.isEmpty ? nil : transitions[transition]
  }

  /// The shape after adding `key` with `attributes`, without its own
  /// transitions.
  func adding(_ key: PropertyKey, _ attributes: PropertyAttributes) -> Shape {
    var next = Shape(keys: keys, entries: entries, positions: positions, slotCount: slotCount)
    next.keys.append(key)
    next.entries.append(ShapeEntry(attributes: attributes, slot: slotCount))
    next.slotCount += attributes.contains(.accessor) ? 2 : 1
    if next.keys.count > Self.linearSearchLimit {
      if next.positions.isEmpty {
        for (position, key) in next.keys.enumerated() { next.positions[key] = position }
      } else {
        next.positions[key] = next.keys.count - 1
      }
    }
    return next
  }
}

/// Every shape of a heap. Shape 0 is the empty shape. Shapes are never
/// collected; dictionary mode keeps scripts that use objects as maps from
/// growing the tree without bound.
struct ShapeTree {
  static let emptyShape: UInt32 = 0
  static let maximumProperties = 64

  private(set) var shapes = [Shape()]

  // These read one field of a shape in place. A subscript returning the
  // whole `Shape` would copy it, retaining and releasing its collections on
  // every property lookup.

  func entry(_ key: PropertyKey, in shape: UInt32) -> ShapeEntry? {
    guard let position = shapes[Int(shape)].position(of: key) else { return nil }
    return shapes[Int(shape)].entries[position]
  }

  func keys(of shape: UInt32) -> [PropertyKey] {
    shapes[Int(shape)].keys
  }

  func propertyCount(of shape: UInt32) -> Int {
    shapes[Int(shape)].keys.count
  }

  func slotCount(of shape: UInt32) -> Int {
    shapes[Int(shape)].slotCount
  }

  /// The shape an object of `shape` has after adding `key` with
  /// `attributes`, made if this is the first time.
  mutating func adding(_ key: PropertyKey, _ attributes: PropertyAttributes, to shape: UInt32)
    -> UInt32
  {
    let transition = Shape.Transition(key: key, attributes: attributes)
    if let next = shapes[Int(shape)].target(of: transition) { return next }
    shapes.append(shapes[Int(shape)].adding(key, attributes))
    let index = UInt32(shapes.count - 1)
    if shapes[Int(shape)].firstTransition == nil {
      shapes[Int(shape)].firstTransition = transition
      shapes[Int(shape)].firstTransitionTarget = index
    } else {
      shapes[Int(shape)].transitions[transition] = index
    }
    return index
  }
}
