/// One step of a tree builder's work, in document order.
enum BuildStep {
  /// Append an element to the current open element and descend into it.
  case open(name: UInt32, className: UInt32)
  /// Append a text node to the current open element.
  case text
  /// Return to the parent of the current open element.
  case close
}

/// A deterministic, page-shaped sequence of build steps.
///
/// The shape imitates a parsed HTML page: most elements a handful of levels deep,
/// and roughly one text node for every element.
struct Workload {
  static let nameCount: UInt32 = 16
  static let classNameCount: UInt32 = 64
  static let maximumDepth = 24

  let steps: [BuildStep]
  let nodeCount: Int
  /// Whether `DOMTree` records its changes while building, and drains them
  /// at the end. The other candidates have no change log and ignore it.
  var recordsChanges = false

  init(nodeCount: Int) {
    var generator = SplitMix64(state: 0x5EED)
    var steps: [BuildStep] = []
    steps.reserveCapacity(nodeCount * 2)
    var depth = 0
    var created = 0
    while created < nodeCount {
      let roll = generator.next() % 100
      if roll < 30 {
        steps.append(.text)
        created += 1
      } else if roll < 65, depth < Self.maximumDepth {
        let name = UInt32(truncatingIfNeeded: generator.next()) % Self.nameCount
        let className = UInt32(truncatingIfNeeded: generator.next()) % Self.classNameCount
        steps.append(.open(name: name, className: className))
        depth += 1
        created += 1
      } else if depth > 0 {
        steps.append(.close)
        depth -= 1
      }
    }
    self.steps = steps
    self.nodeCount = nodeCount
  }
}

/// A small, fast, seedable random number generator, so every run builds the same tree.
struct SplitMix64 {
  var state: UInt64

  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var mixed = state
    mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    return mixed ^ (mixed >> 31)
  }
}
