/// Candidate: objects are rows in one array, named by their index, and every
/// object's slots are a range of one shared array of values. No allocation per
/// object, and no reference counting anywhere. A mark-sweep collector puts
/// unreachable rows on a free list; rows never move.
///
/// The slot ranges are private to the heap, so the slot array can be
/// compacted without changing any object's identity. This prototype gives
/// every object four slots; the engine needs ranges that grow, which it gets
/// by moving the range to the end of the array and compacting later.
struct SlotPoolHeap: HeapCandidate {
  static let title = "index arena, shared slot array"
  static let unsafeLines = 0

  struct Row {
    var firstSlot: UInt32
    var slotCount: UInt32
    var live: Bool
  }

  var rows: [Row] = []
  var slots: [UInt64] = []
  var marks: [Bool] = []
  var freeRows: [Int] = []
  var root = IndexValue.undefined

  mutating func allocate(slotCount: Int) -> Int {
    if let index = freeRows.last, Int(rows[index].slotCount) == slotCount {
      freeRows.removeLast()
      rows[index].live = true
      return index
    }
    rows.append(Row(firstSlot: UInt32(slots.count), slotCount: UInt32(slotCount), live: true))
    slots.append(contentsOf: repeatElement(IndexValue.undefined, count: slotCount))
    marks.append(false)
    return rows.count - 1
  }

  func slot(_ slot: Int, of index: Int) -> UInt64 {
    slots[Int(rows[index].firstSlot) + slot]
  }

  mutating func setSlot(_ slot: Int, of index: Int, to value: UInt64) {
    slots[Int(rows[index].firstSlot) + slot] = value
  }

  mutating func build(_ workload: HeapWorkload) {
    rows.reserveCapacity(workload.objectCount)
    slots.reserveCapacity(workload.objectCount * Slot.count)
    marks.reserveCapacity(workload.objectCount)
    for serial in 0..<workload.objectCount {
      let index = allocate(slotCount: Slot.count)
      setSlot(Slot.weight, of: index, to: IndexValue.number(workload.weight(ofSerial: serial)))
      setSlot(Slot.serial, of: index, to: IndexValue.number(Double(serial)))
    }
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      let index = chain[position]
      setSlot(
        Slot.next, of: index, to: IndexValue.object(chain[(position + 1) % workload.objectCount]))
      setSlot(Slot.other, of: index, to: IndexValue.object(chain[workload.initialOthers[position]]))
    }
    root = IndexValue.object(chain[0])
  }

  func chase(steps: Int) -> Double {
    var sum = 0.0
    var current = root
    for _ in 0..<steps {
      guard let index = IndexValue.index(current) else { break }
      sum += Double(bitPattern: slot(Slot.weight, of: index))
      current = slot(Slot.next, of: index)
    }
    return sum
  }

  mutating func rewire(_ workload: HeapWorkload) {
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      setSlot(
        Slot.other, of: chain[position],
        to: IndexValue.object(chain[workload.rewireTargets[position]]))
    }
  }

  mutating func dropHalf(objectCount: Int) {
    var current = root
    for _ in 0..<objectCount / 2 {
      guard let survivor = IndexValue.index(current),
        let skipped = IndexValue.index(slot(Slot.next, of: survivor))
      else { break }
      setSlot(Slot.next, of: survivor, to: slot(Slot.next, of: skipped))
      setSlot(Slot.other, of: survivor, to: current)
      current = slot(Slot.next, of: survivor)
    }
  }

  mutating func collect() -> Int {
    let live = mark()
    for index in rows.indices {
      if marks[index] {
        marks[index] = false
      } else if rows[index].live {
        rows[index].live = false
        let first = Int(rows[index].firstSlot)
        for slot in first..<first + Int(rows[index].slotCount) {
          slots[slot] = IndexValue.undefined
        }
        freeRows.append(index)
      }
    }
    return live
  }

  mutating func trace() -> Int {
    let live = mark()
    for index in marks.indices { marks[index] = false }
    return live
  }

  mutating func teardown() {
    rows = []
    slots = []
    marks = []
    freeRows = []
  }

  private mutating func mark() -> Int {
    var gray: [Int] = []
    var live = 0
    if let index = IndexValue.index(root) { gray.append(index) }
    while let index = gray.popLast() {
      guard !marks[index] else { continue }
      marks[index] = true
      live += 1
      let first = Int(rows[index].firstSlot)
      for slot in first..<first + Int(rows[index].slotCount) {
        if let child = IndexValue.index(slots[slot]), !marks[child] { gray.append(child) }
      }
    }
    return live
  }
}
