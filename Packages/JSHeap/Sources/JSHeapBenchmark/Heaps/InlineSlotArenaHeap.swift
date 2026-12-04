/// Candidate: objects are fixed-size rows in one array, named by their index.
/// Each row holds the object's first four slots inline (an `InlineArray`),
/// and a range of a shared overflow array for the rest, so the common object
/// is one row and one cache line. The row also carries the fields the engine
/// needs (a shape and the overflow range) so its size is honest, though this
/// workload never overflows. A mark-sweep collector puts unreachable rows on
/// a free list; rows never move.
struct InlineSlotArenaHeap: HeapCandidate {
  static let title = "index arena, inline slots in the row"
  static let unsafeLines = 0

  struct Row {
    var shape: UInt32 = 0
    var firstOverflowSlot: UInt32 = 0
    var overflowCount: UInt32 = 0
    var live = true
    var marked = false
    var slots = InlineArray<4, UInt64>(repeating: IndexValue.undefined)
  }

  var rows: [Row] = []
  var overflow: [UInt64] = []
  var freeRows: [Int] = []
  var root = IndexValue.undefined

  mutating func allocate() -> Int {
    if let index = freeRows.popLast() {
      rows[index] = Row()
      return index
    }
    rows.append(Row())
    return rows.count - 1
  }

  mutating func build(_ workload: HeapWorkload) {
    rows.reserveCapacity(workload.objectCount)
    for serial in 0..<workload.objectCount {
      let index = allocate()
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
        chain[workload.rewireTargets[position]])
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
      if rows[index].marked {
        rows[index].marked = false
      } else if rows[index].live {
        rows[index] = Row(live: false)
        freeRows.append(index)
      }
    }
    return live
  }

  mutating func trace() -> Int {
    let live = mark()
    for index in rows.indices { rows[index].marked = false }
    return live
  }

  mutating func teardown() {
    rows = []
    overflow = []
    freeRows = []
  }

  private mutating func mark() -> Int {
    var gray: [Int] = []
    var live = 0
    if let index = IndexValue.index(root) { gray.append(index) }
    while let index = gray.popLast() {
      guard !rows[index].marked else { continue }
      rows[index].marked = true
      live += 1
      for slot in 0..<4 {
        if let child = IndexValue.index(rows[index].slots[slot]) { gray.append(child) }
      }
    }
    return live
  }
}
