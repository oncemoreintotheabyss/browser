/// A table of values with a free list, for the embedder's persistent roots
/// and weak references. A released slot holds `JSValue.empty` until reused.
struct SlotTable {
  private(set) var values: [JSValue] = []
  private var freeSlots: [Int] = []

  mutating func insert(_ value: JSValue) -> Int {
    if let slot = freeSlots.popLast() {
      values[slot] = value
      return slot
    }
    values.append(value)
    return values.count - 1
  }

  subscript(slot: Int) -> JSValue {
    get { values[slot] }
    set { values[slot] = newValue }
  }

  mutating func remove(_ slot: Int) {
    precondition(!values[slot].isEmpty, "Released the same slot twice")
    values[slot] = .empty
    freeSlots.append(slot)
  }
}
