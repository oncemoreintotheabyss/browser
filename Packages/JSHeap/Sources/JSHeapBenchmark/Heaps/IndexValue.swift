/// The NaN-boxed values the index-addressed heap candidates store: a double
/// as itself, or an object as a tag and a 32-bit index into the heap's rows.
enum IndexValue {
  static let objectTag: UInt64 = 0xFFFE_0000_0000_0000
  static let undefined: UInt64 = 0xFFF9_0000_0000_0000

  static func object(_ index: Int) -> UInt64 {
    objectTag | UInt64(UInt32(index))
  }

  static func index(_ value: UInt64) -> Int? {
    value & 0xFFFF_0000_0000_0000 == objectTag ? Int(UInt32(truncatingIfNeeded: value)) : nil
  }

  static func number(_ number: Double) -> UInt64 {
    number.bitPattern
  }
}

/// Slot numbers of the workload's four properties. In the engine a shape maps
/// a property key to its slot.
enum Slot {
  static let weight = 0
  static let next = 1
  static let other = 2
  static let serial = 3
  static let count = 4
}
