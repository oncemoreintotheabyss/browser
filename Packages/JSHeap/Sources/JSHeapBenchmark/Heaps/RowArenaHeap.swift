/// Candidate: objects are rows in one array, named by their index, and each
/// row owns a Swift array of slots. This is the obvious way to give every
/// object a variable number of slots in safe Swift. A mark-sweep collector
/// puts unreachable rows on a free list; rows never move.
struct RowArenaHeap: HeapCandidate {
  static let title = "index arena, slot array per object"
  static let unsafeLines = 0

  struct Row {
    var slots: ContiguousArray<UInt64>
    var live: Bool
  }

  var rows: [Row] = []
  var marks: [Bool] = []
  var freeRows: [Int] = []
  var root = IndexValue.undefined

  mutating func allocate(slotCount: Int) -> Int {
    let slots = ContiguousArray(repeating: IndexValue.undefined, count: slotCount)
    if let index = freeRows.popLast() {
      rows[index] = Row(slots: slots, live: true)
      return index
    }
    rows.append(Row(slots: slots, live: true))
    marks.append(false)
    return rows.count - 1
  }

  mutating func build(_ workload: HeapWorkload) {
    rows.reserveCapacity(workload.objectCount)
    marks.reserveCapacity(workload.objectCount)
    for serial in 0..<workload.objectCount {
      let index = allocate(slotCount: Slot.count)
      rows[index].slots[Slot.weight] = IndexValue.number(workload.weight(ofSerial: serial))
      rows[index].slots[Slot.serial] = IndexValue.number(Double(serial))
    }
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      let index = chain[position]
      rows[index].slots[Slot.next] = IndexValue.object(chain[(position + 1) % workload.objectCount])
      rows[index].slots[Slot.other] = IndexValue.object(chain[workload.initialOthers[position]])
    }
    root = IndexValue.object(chain[0])
  }

  func chase(steps: Int) -> Double {
    var sum = 0.0
    var current = root
    for _ in 0..<steps {
      guard let index = IndexValue.index(current) else { break }
      sum += Double(bitPattern: rows[index].slots[Slot.weight])
      current = rows[index].slots[Slot.next]
    }
    return sum
  }

  mutating func rewire(_ workload: HeapWorkload) {
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      rows[chain[position]].slots[Slot.other] = IndexValue.object(
        chain[workload.rewireTargets[position]]
      )
    }
  }

  mutating func dropHalf(objectCount: Int) {
    var current = root
    for _ in 0..<objectCount / 2 {
      guard let survivor = IndexValue.index(current),
        let skipped = IndexValue.index(rows[survivor].slots[Slot.next])
      else { break }
      rows[survivor].slots[Slot.next] = rows[skipped].slots[Slot.next]
      rows[survivor].slots[Slot.other] = current
      current = rows[survivor].slots[Slot.next]
    }
  }

  mutating func collect() -> Int {
    let live = mark()
    for index in rows.indices {
      if marks[index] {
        marks[index] = false
      } else if rows[index].live {
        rows[index] = Row(slots: [], live: false)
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
      for slot in rows[index].slots {
        if let child = IndexValue.index(slot), !marks[child] { gray.append(child) }
      }
    }
    return live
  }
}
