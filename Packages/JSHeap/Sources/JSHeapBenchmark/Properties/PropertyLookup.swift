/// How an object finds a named property: a dictionary per object, a list of
/// pairs per object, or a shape shared by every object built the same way,
/// with and without an inline cache.
///
/// Every object gets the same eight properties in the same order, as objects
/// made by one constructor or one literal do. Keys are atoms (small integers).
enum PropertyLookup {
  static let keys: [UInt32] = Array(100..<108)
  static let soughtKey: UInt32 = 105

  struct Shape {
    var parent: Int
    var key: UInt32
    var slot: Int
    var transitions: [UInt32: Int] = [:]
  }

  struct ShapedObject {
    var shape = 0
    var slots = InlineArray<8, UInt64>(repeating: 0)
  }

  /// The transition tree: shape 0 is the empty shape.
  struct ShapeTree {
    var shapes = [Shape(parent: -1, key: 0, slot: -1)]

    mutating func adding(_ key: UInt32, to shape: Int) -> Int {
      if let next = shapes[shape].transitions[key] { return next }
      shapes.append(Shape(parent: shape, key: key, slot: shapes[shape].slot + 1))
      shapes[shape].transitions[key] = shapes.count - 1
      return shapes.count - 1
    }

    /// Walks from the shape toward the root, as an uncached lookup does.
    func slot(of key: UInt32, in shape: Int) -> Int? {
      var current = shape
      while current > 0 {
        if shapes[current].key == key { return shapes[current].slot }
        current = shapes[current].parent
      }
      return nil
    }
  }

  /// A monomorphic inline cache: the shape last seen at one property access
  /// site, and where the property was in it.
  struct InlineCache {
    var shape = -1
    var slot = 0
  }

  static func measure(objectCount: Int, rounds: Int) -> [[String]] {
    var dictionary = (build: Timing(), lookup: Timing(), bytes: 0)
    var pairs = (build: Timing(), lookup: Timing(), bytes: 0)
    var shaped = (build: Timing(), lookup: Timing(), bytes: 0)
    var cached = Timing()
    var answers = [UInt64](repeating: 0, count: 4)
    for _ in 0..<rounds {
      var before = bytesInUse()
      var dictionaries: [[UInt32: UInt64]] = []
      dictionary.build.record { dictionaries = buildDictionaries(objectCount) }
      dictionary.bytes = (bytesInUse() - before) / objectCount
      dictionary.lookup.record { answers[0] = sumDictionaries(dictionaries) }
      before = bytesInUse()
      var pairLists: [[(key: UInt32, value: UInt64)]] = []
      pairs.build.record { pairLists = buildPairs(objectCount) }
      pairs.bytes = (bytesInUse() - before) / objectCount
      pairs.lookup.record { answers[1] = sumPairs(pairLists) }
      before = bytesInUse()
      var tree = ShapeTree()
      var objects: [ShapedObject] = []
      shaped.build.record { objects = buildShaped(objectCount, &tree) }
      shaped.bytes = (bytesInUse() - before) / objectCount
      shaped.lookup.record { answers[2] = sumShaped(objects, tree) }
      cached.record { answers[3] = sumCached(objects, tree) }
    }
    precondition(Set(answers).count == 1, "property lookup candidates disagree")
    return [
      [
        "dictionary per object", "\(dictionary.bytes)", dictionary.build.perItem(objectCount),
        dictionary.lookup.perItem(objectCount),
      ],
      [
        "key-value pairs per object", "\(pairs.bytes)", pairs.build.perItem(objectCount),
        pairs.lookup.perItem(objectCount),
      ],
      [
        "shapes, uncached lookup", "\(shaped.bytes)", shaped.build.perItem(objectCount),
        shaped.lookup.perItem(objectCount),
      ],
      [
        "shapes, inline cache", "\(shaped.bytes)", shaped.build.perItem(objectCount),
        cached.perItem(objectCount),
      ],
    ]
  }

  static func buildDictionaries(_ count: Int) -> [[UInt32: UInt64]] {
    (0..<count).map { serial in
      var object: [UInt32: UInt64] = [:]
      for key in keys { object[key] = UInt64(serial) &+ UInt64(key) }
      return object
    }
  }

  static func sumDictionaries(_ objects: [[UInt32: UInt64]]) -> UInt64 {
    objects.reduce(0) { $0 &+ ($1[soughtKey] ?? 0) }
  }

  static func buildPairs(_ count: Int) -> [[(key: UInt32, value: UInt64)]] {
    (0..<count).map { serial in keys.map { (key: $0, value: UInt64(serial) &+ UInt64($0)) } }
  }

  static func sumPairs(_ objects: [[(key: UInt32, value: UInt64)]]) -> UInt64 {
    objects.reduce(0) { sum, object in sum &+ (object.first { $0.key == soughtKey }?.value ?? 0) }
  }

  static func buildShaped(_ count: Int, _ tree: inout ShapeTree) -> [ShapedObject] {
    var objects: [ShapedObject] = []
    objects.reserveCapacity(count)
    for serial in 0..<count {
      var object = ShapedObject()
      for key in keys {
        object.shape = tree.adding(key, to: object.shape)
        object.slots[tree.shapes[object.shape].slot] = UInt64(serial) &+ UInt64(key)
      }
      objects.append(object)
    }
    return objects
  }

  static func sumShaped(_ objects: [ShapedObject], _ tree: ShapeTree) -> UInt64 {
    objects.reduce(0) { sum, object in
      guard let slot = tree.slot(of: soughtKey, in: object.shape) else { return sum }
      return sum &+ object.slots[slot]
    }
  }

  static func sumCached(_ objects: [ShapedObject], _ tree: ShapeTree) -> UInt64 {
    var cache = InlineCache()
    var sum: UInt64 = 0
    for object in objects {
      if object.shape != cache.shape {
        guard let slot = tree.slot(of: soughtKey, in: object.shape) else { continue }
        cache = InlineCache(shape: object.shape, slot: slot)
      }
      sum &+= object.slots[cache.slot]
    }
    return sum
  }
}
