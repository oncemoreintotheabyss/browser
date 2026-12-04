/// Candidate: a Swift enum whose objects and strings are 32-bit heap indices
/// instead of class references. No reference counting, but the tag does not
/// fit beside a double, so the value is 9 bytes with a stride of 16.
enum IndexPayloadEnumValue: ValueCandidate {
  static let title = "enum, index payloads"

  case boolean(Bool)
  case number(Double)
  case object(UInt32)
  case string(UInt32)
  case undefined

  static func make(_ item: ValueItem, in world: ValueWorld) -> Self {
    switch item {
    case .boolean(let value): .boolean(value)
    case .fraction(let value): .number(value)
    case .integer(let value): .number(Double(value))
    case .object(let index): .object(UInt32(index))
    case .string(let index): .string(UInt32(index))
    case .undefined: .undefined
    }
  }

  func number(in world: ValueWorld) -> Double? {
    if case .number(let value) = self { return value }
    return nil
  }

  var isObject: Bool {
    if case .object = self { return true }
    return false
  }

  func strictlyEquals(_ other: Self, in world: ValueWorld) -> Bool {
    switch (self, other) {
    case (.boolean(let left), .boolean(let right)): left == right
    case (.number(let left), .number(let right)): left == right
    case (.object(let left), .object(let right)): left == right
    case (.string(let left), .string(let right)): left == right
    case (.undefined, .undefined): true
    default: false
    }
  }
}
