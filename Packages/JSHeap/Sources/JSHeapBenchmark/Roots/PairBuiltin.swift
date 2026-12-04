/// A built-in that allocates twice: it makes an object, makes a second one,
/// and stores the second in the first. Between the two allocations the first
/// object is held only by a Swift local, which the collector cannot see, so
/// each root mechanism has to make it visible some other way.
protocol PairBuiltin {
  static var title: String { get }
  static var trigger: RootingHeap.Trigger { get }
  static func call(_ heap: inout RootingHeap, serial: Double) -> UInt64
}

/// No rooting at all, and the collector may run inside `allocate`. Wrong: it
/// is here to show the failure the other mechanisms prevent.
enum UnrootedPair: PairBuiltin {
  static let title = "no rooting, collects inside allocation (wrong)"
  static let trigger = RootingHeap.Trigger.insideAllocation

  static func call(_ heap: inout RootingHeap, serial: Double) -> UInt64 {
    let first = heap.allocate(serial: serial)
    let second = heap.allocate(serial: serial + 0.5)
    heap.setSlot(1, of: first, to: second)
    return first
  }
}

/// No rooting, because the collector only runs at the interpreter's
/// safepoints and a built-in that does not call back into scripts never
/// reaches one.
enum SafepointPair: PairBuiltin {
  static let title = "collect only at safepoints"
  static let trigger = RootingHeap.Trigger.atSafepoints

  static func call(_ heap: inout RootingHeap, serial: Double) -> UInt64 {
    let first = heap.allocate(serial: serial)
    let second = heap.allocate(serial: serial + 0.5)
    heap.setSlot(1, of: first, to: second)
    return first
  }
}

/// Handle scope: the first object goes on the heap's handle stack, which is
/// a root, until the scope ends.
enum HandleScopePair: PairBuiltin {
  static let title = "handle scope"
  static let trigger = RootingHeap.Trigger.insideAllocation

  static func call(_ heap: inout RootingHeap, serial: Double) -> UInt64 {
    heap.withHandleScope { heap in
      let first = heap.root(heap.allocate(serial: serial))
      let second = heap.allocate(serial: serial + 0.5)
      heap.setSlot(1, of: heap[first], to: second)
      return heap[first]
    }
  }
}

/// Register file: the built-in is given scratch registers in its frame, and
/// the register file is a root.
enum RegisterFilePair: PairBuiltin {
  static let title = "scratch register in the register file"
  static let trigger = RootingHeap.Trigger.insideAllocation
  static let scratch = RootingMeasurement.resultRegisters

  static func call(_ heap: inout RootingHeap, serial: Double) -> UInt64 {
    heap.registers[scratch] = heap.allocate(serial: serial)
    let second = heap.allocate(serial: serial + 0.5)
    heap.setSlot(1, of: heap.registers[scratch], to: second)
    return heap.registers[scratch]
  }
}

/// Pinned handle: the first object is entered in a table of roots and
/// removed again when the built-in is done.
enum PinnedPair: PairBuiltin {
  static let title = "pinned handle"
  static let trigger = RootingHeap.Trigger.insideAllocation

  static func call(_ heap: inout RootingHeap, serial: Double) -> UInt64 {
    let pin = heap.pin(heap.allocate(serial: serial))
    defer { heap.unpin(pin) }
    let second = heap.allocate(serial: serial + 0.5)
    heap.setSlot(1, of: heap.pinned[pin], to: second)
    return heap.pinned[pin]
  }
}

/// A handle names a position on the heap's handle stack.
struct Handle {
  let position: Int
}

extension RootingHeap {
  /// Runs `body`, then pops every handle it pushed.
  mutating func withHandleScope<Result>(_ body: (inout RootingHeap) -> Result) -> Result {
    let base = handles.count
    let result = body(&self)
    handles.removeSubrange(base...)
    return result
  }

  mutating func root(_ value: UInt64) -> Handle {
    handles.append(value)
    return Handle(position: handles.count - 1)
  }

  subscript(handle: Handle) -> UInt64 {
    handles[handle.position]
  }
}
