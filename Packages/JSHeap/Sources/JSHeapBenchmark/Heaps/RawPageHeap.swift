/// Candidate: the heap allocates its own pages of raw memory and carves them
/// into fixed-size cells: a header word (mark and live bits) and four slots.
/// Values are NaN-boxed addresses. A mark-sweep collector threads dead cells
/// onto a free list. This is how engines written in C and C++ do it, and the
/// upper bound on speed for the designs measured here.
///
/// Every access is pointer arithmetic with no bounds check, and a stale value
/// is a dangling pointer.
struct RawPageHeap: HeapCandidate {
  static let title = "raw pages, fixed cells, pointer values"
  static let unsafeLines = 40

  static let objectTag: UInt64 = 0xFFFE_0000_0000_0000
  static let payloadMask: UInt64 = 0x0000_FFFF_FFFF_FFFF
  static let cellWords = 1 + Slot.count
  static let cellsPerPage = 1_024
  static let markBit: UInt64 = 1
  static let liveBit: UInt64 = 2

  typealias Cell = UnsafeMutablePointer<UInt64>

  var pages: [Cell] = []
  var nextCellInPage = cellsPerPage
  var freeCells: [Cell] = []
  var root = IndexValue.undefined
  /// Cells in allocation order, kept from building until rewiring, as the
  /// other candidates can find an object by its serial number.
  var bySerial: [Cell] = []

  static func value(_ cell: Cell) -> UInt64 {
    objectTag | UInt64(UInt(bitPattern: cell))
  }

  static func cell(_ value: UInt64) -> Cell? {
    guard value & 0xFFFF_0000_0000_0000 == objectTag else { return nil }
    return Cell(bitPattern: UInt(value & payloadMask))
  }

  mutating func allocate() -> Cell {
    let cell: Cell
    if let reused = freeCells.popLast() {
      cell = reused
    } else {
      if nextCellInPage == Self.cellsPerPage {
        pages.append(Cell.allocate(capacity: Self.cellWords * Self.cellsPerPage))
        pages[pages.count - 1].initialize(repeating: 0, count: Self.cellWords * Self.cellsPerPage)
        nextCellInPage = 0
      }
      cell = pages[pages.count - 1] + nextCellInPage * Self.cellWords
      nextCellInPage += 1
    }
    cell[0] = Self.liveBit
    for slot in 1...Slot.count { cell[slot] = IndexValue.undefined }
    return cell
  }

  mutating func build(_ workload: HeapWorkload) {
    bySerial.reserveCapacity(workload.objectCount)
    for serial in 0..<workload.objectCount {
      let cell = allocate()
      cell[1 + Slot.weight] = IndexValue.number(workload.weight(ofSerial: serial))
      cell[1 + Slot.serial] = IndexValue.number(Double(serial))
      bySerial.append(cell)
    }
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      let cell = bySerial[chain[position]]
      cell[1 + Slot.next] = Self.value(bySerial[chain[(position + 1) % workload.objectCount]])
      cell[1 + Slot.other] = Self.value(bySerial[chain[workload.initialOthers[position]]])
    }
    root = Self.value(bySerial[chain[0]])
  }

  func chase(steps: Int) -> Double {
    var sum = 0.0
    var current = root
    for _ in 0..<steps {
      guard let cell = Self.cell(current) else { break }
      sum += Double(bitPattern: cell[1 + Slot.weight])
      current = cell[1 + Slot.next]
    }
    return sum
  }

  mutating func rewire(_ workload: HeapWorkload) {
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      bySerial[chain[position]][1 + Slot.other] = Self.value(
        bySerial[chain[workload.rewireTargets[position]]])
    }
    bySerial = []
  }

  mutating func dropHalf(objectCount: Int) {
    var current = root
    for _ in 0..<objectCount / 2 {
      guard let survivor = Self.cell(current), let skipped = Self.cell(survivor[1 + Slot.next])
      else { break }
      survivor[1 + Slot.next] = skipped[1 + Slot.next]
      survivor[1 + Slot.other] = current
      current = survivor[1 + Slot.next]
    }
  }

  mutating func collect() -> Int {
    let live = mark()
    forEachAllocatedCell { cell in
      if cell[0] & Self.markBit != 0 {
        cell[0] &= ~Self.markBit
      } else if cell[0] & Self.liveBit != 0 {
        cell[0] = 0
        freeCells.append(cell)
      }
    }
    return live
  }

  mutating func trace() -> Int {
    let live = mark()
    forEachAllocatedCell { $0[0] &= ~Self.markBit }
    return live
  }

  mutating func teardown() {
    for page in pages { page.deallocate() }
    pages = []
    freeCells = []
    nextCellInPage = Self.cellsPerPage
  }

  private func forEachAllocatedCell(_ body: (Cell) -> Void) {
    for (pageNumber, page) in pages.enumerated() {
      let used = pageNumber == pages.count - 1 ? nextCellInPage : Self.cellsPerPage
      for cellNumber in 0..<used { body(page + cellNumber * Self.cellWords) }
    }
  }

  private func mark() -> Int {
    var gray: [Cell] = []
    var live = 0
    if let cell = Self.cell(root) { gray.append(cell) }
    while let cell = gray.popLast() {
      guard cell[0] & Self.markBit == 0 else { continue }
      cell[0] |= Self.markBit
      live += 1
      for slot in 1...Slot.count {
        if let child = Self.cell(cell[slot]), child[0] & Self.markBit == 0 { gray.append(child) }
      }
    }
    return live
  }
}
