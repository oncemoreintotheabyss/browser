/// What it costs to make the heap a class that everything holds a reference
/// to, against a noncopyable struct that its owner passes `inout`.
///
/// A class's stored properties are checked for exclusive access at run time
/// on every mutation, because the compiler cannot see who else holds the
/// object. A struct passed `inout` is checked at compile time.
enum HeapOwnership {
  struct Row {
    var slots = InlineArray<4, UInt64>(repeating: IndexValue.undefined)
  }

  final class ClassHeap {
    var rows: [Row] = []

    func allocate() -> Int {
      rows.append(Row())
      return rows.count - 1
    }

    func setSlot(_ slot: Int, of index: Int, to value: UInt64) {
      rows[index].slots[slot] = value
    }

    func slot(_ slot: Int, of index: Int) -> UInt64 {
      rows[index].slots[slot]
    }
  }

  struct NoncopyableHeap: ~Copyable {
    var rows: [Row] = []

    mutating func allocate() -> Int {
      rows.append(Row())
      return rows.count - 1
    }

    mutating func setSlot(_ slot: Int, of index: Int, to value: UInt64) {
      rows[index].slots[slot] = value
    }

    func slot(_ slot: Int, of index: Int) -> UInt64 {
      rows[index].slots[slot]
    }
  }

  /// What a built-in does, behind a call the optimizer cannot see through,
  /// as the interpreter's call to a built-in will be.
  @inline(never)
  static func allocateAndStore(_ heap: ClassHeap, _ value: Int) -> UInt64 {
    let index = heap.allocate()
    heap.setSlot(value & 3, of: index, to: UInt64(value))
    return heap.slot(value & 3, of: index)
  }

  @inline(never)
  static func allocateAndStore(_ heap: inout NoncopyableHeap, _ value: Int) -> UInt64 {
    let index = heap.allocate()
    heap.setSlot(value & 3, of: index, to: UInt64(value))
    return heap.slot(value & 3, of: index)
  }

  /// Allocate an object, write a slot and read it back, in a function that is
  /// not inlined: nanoseconds per object for each owner.
  static func measure(count: Int, rounds: Int) -> [[String]] {
    var classTiming = Timing()
    var structTiming = Timing()
    var answers: [UInt64] = [0, 0]
    for _ in 0..<rounds {
      classTiming.record {
        let heap = ClassHeap()
        for index in 0..<count { answers[0] &+= allocateAndStore(heap, index) }
      }
      structTiming.record {
        var heap = NoncopyableHeap()
        for index in 0..<count { answers[1] &+= allocateAndStore(&heap, index) }
      }
    }
    precondition(answers[0] == answers[1], "the two owners disagree")
    return [
      ["final class, shared reference", classTiming.perItem(count)],
      ["noncopyable struct, passed inout", structTiming.perItem(count)],
    ]
  }
}
