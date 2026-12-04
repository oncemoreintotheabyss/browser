/// A table of values with a free list, for the embedder's persistent roots
/// and weak references.
struct SlotTable {
  private(set) var values: [JSValue] = []
  private var inUse: [Bool] = []
  private var freeSlots: [Int] = []

  mutating func insert(_ value: JSValue) -> Int {
    if let slot = freeSlots.popLast() {
      values[slot] = value
      inUse[slot] = true
      return slot
    }
    values.append(value)
    inUse.append(true)
    return values.count - 1
  }

  subscript(slot: Int) -> JSValue {
    get {
      precondition(inUse[slot], "Used a released persistent root or weak reference")
      return values[slot]
    }
    set {
      precondition(inUse[slot], "Used a released persistent root or weak reference")
      values[slot] = newValue
    }
  }

  /// Releases the slot. A released slot holds `JSValue.empty` until reused.
  mutating func remove(_ slot: Int) {
    precondition(inUse[slot], "Released the same persistent root or weak reference twice")
    values[slot] = .empty
    inUse[slot] = false
    freeSlots.append(slot)
  }

  /// Empties the slot without releasing it: a weak reference whose target
  /// died.
  mutating func clearValue(at slot: Int) {
    values[slot] = .empty
  }
}
