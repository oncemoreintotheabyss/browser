@testable import JSHeap

/// Both collection policies. Object tests run under each, calling a
/// safepoint between steps: under `.stress` every safepoint is a full
/// collection that never reuses a row, so a cell the test still uses but
/// the collector freed traps on the next access.
let policies: [CollectionPolicy] = [.standard, .stress]

extension CollectionPolicy: CustomStringConvertible {
  public var description: String { collectsAtEverySafepoint ? "stress" : "standard" }
}

extension JSHeap {
  /// A new ordinary object, kept alive by the root stack for the rest of
  /// the test.
  mutating func rootedObject(prototype: JSObject? = nil) -> JSObject {
    let object = makeObject(prototype: prototype)
    _ = root(.object(object))
    return object
  }

  /// A new array, kept alive by the root stack for the rest of the test.
  mutating func rootedArray(length: UInt64 = 0) throws -> JSObject {
    let array = try makeArray(length: length, prototype: nil)
    _ = root(.object(array))
    return array
  }

  /// A new string, kept alive by the root stack for the rest of the test.
  mutating func rootedString(_ string: String) -> JSValue {
    let value = JSValue.string(makeString(string))
    _ = root(value)
    return value
  }

  /// The value [[Get]] found, or nil when it would call a getter.
  func value(_ object: JSObject, _ key: PropertyKey) -> JSValue? {
    if case .value(let value) = get(object, key) { return value }
    return nil
  }

  /// The own keys rendered as strings, for comparing orders.
  func keyNames(_ object: JSObject) -> [String] {
    ownPropertyKeys(object).map { key in
      if let index = key.arrayIndex { return String(index) }
      if let atom = key.atom { return repairedSwiftString(of: atom) }
      return "symbol"
    }
  }
}
