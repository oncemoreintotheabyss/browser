/// A value representation under comparison.
///
/// Every candidate stores the same mix of values and answers the same
/// questions, so the harness can check they agree before trusting the timings.
protocol ValueCandidate {
  static var title: String { get }

  static func make(_ item: ValueItem, in world: ValueWorld) -> Self

  /// The Number this value holds, or nil when it is not a Number.
  func number(in world: ValueWorld) -> Double?

  var isObject: Bool { get }

  /// IsStrictlyEqual for the kinds in the workload.
  func strictlyEquals(_ other: Self, in world: ValueWorld) -> Bool
}

/// One value of the workload, described independently of any representation.
enum ValueItem {
  case boolean(Bool)
  case fraction(Double)
  case integer(Int32)
  case object(Int)
  case string(Int)
  case undefined
}

/// What a representation may need besides its own bits: the objects and
/// strings that class payloads point at, and the boxes of doubles for a
/// representation that cannot hold a double inline.
final class ValueWorld {
  let objects: [ObjectBox]
  let strings: [StringBox]
  var doubles: [Double] = []

  init(objectCount: Int, stringCount: Int) {
    objects = (0..<objectCount).map { ObjectBox(identifier: $0) }
    strings = (0..<stringCount).map { StringBox(identifier: $0) }
  }
}

/// A stand-in for an object allocated as a Swift class.
final class ObjectBox {
  let identifier: Int

  init(identifier: Int) {
    self.identifier = identifier
  }
}

/// A stand-in for a string allocated as a Swift class. Strings in the workload
/// are all distinct, so identity is equality.
final class StringBox {
  let identifier: Int

  init(identifier: Int) {
    self.identifier = identifier
  }
}

/// The values every candidate stores: 40% small integers, 20% fractions, 20%
/// objects, 10% strings, 10% undefined or booleans, in a seeded random order.
struct ValueWorkload {
  let items: [ValueItem]
  let objectCount = 1_000
  let stringCount = 1_000

  init(count: Int) {
    var random = SplitMix(state: 42)
    var items: [ValueItem] = []
    items.reserveCapacity(count)
    for _ in 0..<count {
      items.append(Self.item(random.below(10), &random))
    }
    self.items = items
  }

  private static func item(_ roll: Int, _ random: inout SplitMix) -> ValueItem {
    switch roll {
    case 0...3: .integer(Int32(random.below(1_000)))
    case 4...5: .fraction(Double(random.below(1_000_000)) / 7)
    case 6...7: .object(random.below(1_000))
    case 8: .string(random.below(1_000))
    default: random.below(2) == 0 ? .undefined : .boolean(random.below(2) == 0)
    }
  }
}
