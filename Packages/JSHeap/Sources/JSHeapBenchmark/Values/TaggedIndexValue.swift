/// Candidate: a 64-bit word with a 3-bit tag in the low bits and an index or
/// a small integer above it. An Int32 is inline; any other double is boxed in
/// a heap table and the value holds the box's index.
struct TaggedIndexValue: ValueCandidate {
  static let title = "tagged 64 bits, int32 inline, boxed doubles"

  enum Tag: UInt64 {
    case integer = 0
    case boxedDouble = 1
    case object = 2
    case string = 3
    case undefined = 4
    case boolean = 6
  }

  let bits: UInt64

  init(_ tag: Tag, payload: UInt64) {
    bits = (payload << 3) | tag.rawValue
  }

  static func make(_ item: ValueItem, in world: ValueWorld) -> Self {
    switch item {
    case .boolean(let value): Self(.boolean, payload: value ? 1 : 0)
    case .fraction(let value): boxing(value, in: world)
    case .integer(let value): Self(.integer, payload: UInt64(UInt32(bitPattern: value)))
    case .object(let index): Self(.object, payload: UInt64(index))
    case .string(let index): Self(.string, payload: UInt64(index))
    case .undefined: Self(.undefined, payload: 0)
    }
  }

  private static func boxing(_ value: Double, in world: ValueWorld) -> Self {
    world.doubles.append(value)
    return Self(.boxedDouble, payload: UInt64(world.doubles.count - 1))
  }

  var tag: UInt64 { bits & 0x7 }

  func number(in world: ValueWorld) -> Double? {
    switch tag {
    case Tag.integer.rawValue: Double(Int32(bitPattern: UInt32(truncatingIfNeeded: bits >> 3)))
    case Tag.boxedDouble.rawValue: world.doubles[Int(bits >> 3)]
    default: nil
    }
  }

  var isObject: Bool { tag == Tag.object.rawValue }

  func strictlyEquals(_ other: Self, in world: ValueWorld) -> Bool {
    if let left = number(in: world), let right = other.number(in: world) {
      return left == right
    }
    return bits == other.bits
  }
}
