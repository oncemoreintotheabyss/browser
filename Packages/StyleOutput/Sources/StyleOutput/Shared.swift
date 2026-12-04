/// A value held behind a reference, so copies share it until one of them is
/// changed (copy on write).
///
/// ``ComputedStyle`` keeps each group of properties in one of these. Most
/// elements leave most groups at their initial values, and a child's
/// inherited groups usually equal its parent's, so most elements of a page
/// point at a handful of shared groups instead of each holding its own copy.
struct Shared<Value: Hashable & Sendable>: Sendable {
  /// The reference. `value` is only ever written while exactly one `Shared`
  /// points here, which is what makes the unchecked conformance sound.
  private final class Storage: @unchecked Sendable {
    var value: Value

    init(_ value: Value) {
      self.value = value
    }
  }

  private var storage: Storage

  /// The value. Setting it copies first when another `Shared` holds the same
  /// storage.
  var value: Value {
    get { storage.value }
    set {
      if isKnownUniquelyReferenced(&storage) {
        storage.value = newValue
      } else {
        storage = Storage(newValue)
      }
    }
  }

  init(_ value: Value) {
    storage = Storage(value)
  }

  /// Whether both point at the same storage, and so are equal without
  /// comparing values.
  func sharesStorage(with other: Self) -> Bool {
    storage === other.storage
  }
}

extension Shared: Hashable {
  static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.storage === rhs.storage || lhs.storage.value == rhs.storage.value
  }

  func hash(into hasher: inout Hasher) {
    hasher.combine(storage.value)
  }
}
