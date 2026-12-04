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
/// Each shape keeps its keys in creation order and a table from key to entry,
/// copied from its parent when made, so lookup is one hash and listing keys
/// is one array. Objects have at most `ShapeTree.maximumProperties` named
/// properties before they go to dictionary mode, which bounds the copying.
///
/// An inline cache validates against a shape by comparing shape numbers: two
/// objects with the same shape number have every named property in the same
/// slot with the same attributes.
struct Shape {
  var keys: [PropertyKey] = []
  var entries: [PropertyKey: ShapeEntry] = [:]
  var slotCount = 0
  var transitions: [Transition: UInt32] = [:]

  struct Transition: Hashable {
    var key: PropertyKey
    var attributes: PropertyAttributes
  }
}

/// Every shape of a heap. Shape 0 is the empty shape. Shapes are never
/// collected; dictionary mode keeps scripts that use objects as maps from
/// growing the tree without bound.
struct ShapeTree {
  static let emptyShape: UInt32 = 0
  static let maximumProperties = 64

  private(set) var shapes = [Shape()]

  subscript(shape: UInt32) -> Shape {
    shapes[Int(shape)]
  }

  /// The shape an object of `shape` has after adding `key` with
  /// `attributes`, made if this is the first time.
  mutating func adding(_ key: PropertyKey, _ attributes: PropertyAttributes, to shape: UInt32)
    -> UInt32
  {
    let transition = Shape.Transition(key: key, attributes: attributes)
    if let next = shapes[Int(shape)].transitions[transition] { return next }
    var next = shapes[Int(shape)]
    next.transitions = [:]
    next.keys.append(key)
    next.entries[key] = ShapeEntry(attributes: attributes, slot: next.slotCount)
    next.slotCount += attributes.contains(.accessor) ? 2 : 1
    shapes.append(next)
    let index = UInt32(shapes.count - 1)
    shapes[Int(shape)].transitions[transition] = index
    return index
  }
}
