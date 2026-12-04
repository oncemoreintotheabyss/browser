/// Candidate: NaN-boxing in 64 bits. A double is stored as itself, with every
/// NaN canonicalized to one bit pattern. Everything else lives inside the
/// negative quiet NaN space: the top 13 bits set, a 3-bit tag, and a 48-bit
/// payload that holds a heap index (here; a pointer would also fit).
struct NaNBoxedValue: ValueCandidate {
  static let title = "NaN-boxed 64 bits, index payload"

  static let boxedPrefix: UInt64 = 0xFFF8_0000_0000_0000
  static let canonicalNaN: UInt64 = 0x7FF8_0000_0000_0000

  enum Tag: UInt64 {
    case undefined = 1
    case boolean = 3
    case string = 4
    case object = 6
  }

  let bits: UInt64

  init(bits: UInt64) {
    self.bits = bits
  }

  init(_ number: Double) {
    bits = number.isNaN ? Self.canonicalNaN : number.bitPattern
  }

  init(_ tag: Tag, payload: UInt64) {
    bits = Self.boxedPrefix | (tag.rawValue << 48) | payload
  }

  static func make(_ item: ValueItem, in world: ValueWorld) -> Self {
    switch item {
    case .boolean(let value): Self(.boolean, payload: value ? 1 : 0)
    case .fraction(let value): Self(value)
    case .integer(let value): Self(Double(value))
    case .object(let index): Self(.object, payload: UInt64(index))
    case .string(let index): Self(.string, payload: UInt64(index))
    case .undefined: Self(.undefined, payload: 0)
    }
  }

  var isNumber: Bool { bits & Self.boxedPrefix != Self.boxedPrefix }

  var tag: UInt64 { (bits >> 48) & 0x7 }

  func number(in world: ValueWorld) -> Double? {
    isNumber ? Double(bitPattern: bits) : nil
  }

  var isObject: Bool { !isNumber && tag == Tag.object.rawValue }

  func strictlyEquals(_ other: Self, in world: ValueWorld) -> Bool {
    if isNumber && other.isNumber {
      return Double(bitPattern: bits) == Double(bitPattern: other.bits)
    }
    return bits == other.bits
  }
}
