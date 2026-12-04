/// A small inline-slot arena with a real mark-sweep collector and every root
/// mechanism under comparison, so a built-in can be written against each and
/// the collector can prove it kept what it should.
///
/// Roots are the interpreter's register file, a stack of handles that scopes
/// push and pop, and a table of pinned handles with a free list.
///
/// It is a noncopyable struct that built-ins receive `inout`, not a class:
/// see `HeapOwnership` for what a class costs.
struct RootingHeap: ~Copyable {
  struct Row {
    var live = true
    var marked = false
    var slots = InlineArray<2, UInt64>(repeating: IndexValue.undefined)
  }

  /// When the collector may run.
  enum Trigger {
    /// Inside `allocate`, so anything a built-in holds must be rooted.
    case insideAllocation
    /// Only when the interpreter calls `safepoint`, between instructions.
    case atSafepoints
  }

  var rows: [Row] = []
  var freeRows: [Int] = []
  var registers: [UInt64]
  var handles: [UInt64] = []
  var pinned: [UInt64] = []
  var freePins: [Int] = []
  let trigger: Trigger
  let interval: Int
  var allocationsSinceCollection = 0

  init(registerCount: Int, trigger: Trigger, interval: Int) {
    registers = Array(repeating: IndexValue.undefined, count: registerCount)
    self.trigger = trigger
    self.interval = interval
  }

  mutating func allocate(serial: Double) -> UInt64 {
    allocationsSinceCollection += 1
    if trigger == .insideAllocation, allocationsSinceCollection >= interval { collect() }
    var row = Row()
    row.slots[0] = IndexValue.number(serial)
    if let index = freeRows.popLast() {
      rows[index] = row
      return IndexValue.object(index)
    }
    rows.append(row)
    return IndexValue.object(rows.count - 1)
  }

  func slot(_ slot: Int, of object: UInt64) -> UInt64 {
    guard let index = IndexValue.index(object) else { return IndexValue.undefined }
    return rows[index].slots[slot]
  }

  mutating func setSlot(_ slot: Int, of object: UInt64, to value: UInt64) {
    guard let index = IndexValue.index(object) else { return }
    rows[index].slots[slot] = value
  }

  mutating func safepoint() {
    if trigger == .atSafepoints, allocationsSinceCollection >= interval { collect() }
  }

  mutating func pin(_ value: UInt64) -> Int {
    if let index = freePins.popLast() {
      pinned[index] = value
      return index
    }
    pinned.append(value)
    return pinned.count - 1
  }

  mutating func unpin(_ index: Int) {
    pinned[index] = IndexValue.undefined
    freePins.append(index)
  }

  mutating func collect() {
    allocationsSinceCollection = 0
    var gray = (registers + handles + pinned).compactMap(IndexValue.index)
    while let index = gray.popLast() {
      guard !rows[index].marked else { continue }
      rows[index].marked = true
      if let child = IndexValue.index(rows[index].slots[1]) { gray.append(child) }
    }
    for index in rows.indices {
      if rows[index].marked {
        rows[index].marked = false
      } else if rows[index].live {
        rows[index] = Row(live: false)
        freeRows.append(index)
      }
    }
  }
}
