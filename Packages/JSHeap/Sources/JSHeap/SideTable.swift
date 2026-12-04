/// Storage that only some objects need (overflow slots, dictionary-mode
/// properties, element stores), kept out of the object's row so rows stay
/// small and plain. A row refers to its entry by index; freed entries are
/// reused.
struct SideTable<Element> {
  static var none: UInt32 { UInt32.max }

  private var entries: [Element?] = []
  private var freeEntries: [UInt32] = []

  mutating func insert(_ element: Element) -> UInt32 {
    if let index = freeEntries.popLast() {
      entries[Int(index)] = element
      return index
    }
    entries.append(element)
    return UInt32(entries.count - 1)
  }

  subscript(index: UInt32) -> Element {
    get {
      guard let element = entries[Int(index)] else { preconditionFailure("Freed side table entry") }
      return element
    }
    _modify {
      guard var element = entries[Int(index)] else { preconditionFailure("Freed side table entry") }
      entries[Int(index)] = nil
      defer { entries[Int(index)] = element }
      yield &element
    }
  }

  mutating func remove(_ index: UInt32) {
    entries[Int(index)] = nil
    freeEntries.append(index)
  }
}
