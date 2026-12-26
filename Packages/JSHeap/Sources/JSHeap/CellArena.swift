/// The rows of one kind of cell, named by index, with what the collector
/// keeps per row: whether it is live, and whether this collection marked it.
///
/// Rows never move. A swept row goes on a free list and is reused by a later
/// allocation, unless the heap is in stress mode, where swept rows are never
/// reused so that a value that outlived its cell keeps naming a dead row and
/// traps on access instead of quietly naming a newer cell.
struct CellArena<Row> {
  private(set) var rows: [Row] = []
  private(set) var live: [Bool] = []
  private(set) var marks: [Bool] = []
  private var freeRows: [UInt32] = []
  private(set) var liveCount = 0
  var reusesRows = true

  mutating func allocate(_ row: Row) -> UInt32 {
    liveCount += 1
    if reusesRows, let index = freeRows.popLast() {
      rows[Int(index)] = row
      live[Int(index)] = true
      return index
    }
    precondition(rows.count < Int(UInt32.max), "The heap is out of cell indices")
    rows.append(row)
    live.append(true)
    marks.append(false)
    return UInt32(rows.count - 1)
  }

  func isLive(_ index: UInt32) -> Bool {
    Int(index) < live.count && live[Int(index)]
  }

  /// The row at `index`, which must be live. In debug builds an access to a
  /// dead row traps: a value outlived its cell, which means a root is missing.
  /// Reading yields the row in place, so reading one field of it copies only
  /// that field, not the whole row.
  subscript(index: UInt32) -> Row {
    _read {
      assert(
        isLive(index), "Access to a dead cell: a value outlived its cell, so a root is missing")
      yield rows[Int(index)]
    }
    _modify {
      assert(
        isLive(index), "Access to a dead cell: a value outlived its cell, so a root is missing")
      yield &rows[Int(index)]
    }
  }

  /// Marks the row. Returns true if it was not marked before, so the caller
  /// knows to trace what it refers to.
  mutating func mark(_ index: UInt32) -> Bool {
    assert(isLive(index), "Marked a dead cell: a value outlived its cell, so a root is missing")
    guard !marks[Int(index)] else { return false }
    marks[Int(index)] = true
    return true
  }

  func isMarked(_ index: UInt32) -> Bool {
    marks[Int(index)]
  }

  /// Frees every live row that was not marked, replacing it with `deadRow`
  /// so it holds no references, and clears every mark. `dying` sees each
  /// row before it is freed.
  mutating func sweep(deadRow: Row, dying: (UInt32, Row) -> Void = { _, _ in }) {
    for index in rows.indices {
      if marks[index] {
        marks[index] = false
      } else if live[index] {
        dying(UInt32(index), rows[index])
        rows[index] = deadRow
        live[index] = false
        liveCount -= 1
        freeRows.append(UInt32(index))
      }
    }
  }
}
