/// Candidate: the idiomatic Swift enum, with objects and strings as class
/// payloads. Every copy of an object or string value is a retain, and every
/// overwrite a release.
enum ClassPayloadEnumValue: ValueCandidate {
  static let title = "enum, class payloads"

  case boolean(Bool)
  case number(Double)
  case object(ObjectBox)
  case string(StringBox)
  case undefined

  static func make(_ item: ValueItem, in world: ValueWorld) -> Self {
    switch item {
    case .boolean(let value): .boolean(value)
    case .fraction(let value): .number(value)
    case .integer(let value): .number(Double(value))
    case .object(let index): .object(world.objects[index])
    case .string(let index): .string(world.strings[index])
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
    case (.object(let left), .object(let right)): left === right
    case (.string(let left), .string(let right)): left === right
    case (.undefined, .undefined): true
    default: false
    }
  }
}
