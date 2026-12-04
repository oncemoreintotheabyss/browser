/// Candidate: every object is a Swift class, but ARC is defeated. The heap
/// holds the one strong reference to each object (an `Unmanaged` retained
/// once); fields hold NaN-boxed values whose payload is the object's address.
/// A mark-sweep collector decides lifetime and releases what it does not
/// reach.
///
/// A stale value is a dangling pointer: reading through it is undefined
/// behavior, not a wrong answer.
struct UnmanagedClassHeap: HeapCandidate {
  static let title = "Unmanaged classes, mark-sweep"
  static let unsafeLines = 14

  static let objectTag: UInt64 = 0xFFFE_0000_0000_0000
  static let payloadMask: UInt64 = 0x0000_FFFF_FFFF_FFFF
  static let undefined: UInt64 = 0xFFF9_0000_0000_0000

  final class Object {
    var weight = UnmanagedClassHeap.undefined
    var next = UnmanagedClassHeap.undefined
    var other = UnmanagedClassHeap.undefined
    var serial = UnmanagedClassHeap.undefined
    var marked = false
  }

  var objects: [Unmanaged<Object>] = []
  var root = Self.undefined

  static func value(_ object: Unmanaged<Object>) -> UInt64 {
    objectTag | UInt64(UInt(bitPattern: object.toOpaque()))
  }

  static func object(_ value: UInt64) -> Unmanaged<Object>? {
    guard value & 0xFFFF_0000_0000_0000 == objectTag,
      let address = UnsafeRawPointer(bitPattern: UInt(value & payloadMask))
    else { return nil }
    return Unmanaged.fromOpaque(address)
  }

  mutating func build(_ workload: HeapWorkload) {
    objects.reserveCapacity(workload.objectCount)
    for serial in 0..<workload.objectCount {
      let object = Object()
      object.weight = Double(workload.weight(ofSerial: serial)).bitPattern
      object.serial = Double(serial).bitPattern
      objects.append(Unmanaged.passRetained(object))
    }
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      let next = Self.value(objects[chain[(position + 1) % workload.objectCount]])
      let other = Self.value(objects[chain[workload.initialOthers[position]]])
      objects[chain[position]]._withUnsafeGuaranteedRef {
        $0.next = next
        $0.other = other
      }
    }
    root = Self.value(objects[chain[0]])
  }

  func chase(steps: Int) -> Double {
    var sum = 0.0
    var current = root
    for _ in 0..<steps {
      guard let object = Self.object(current) else { break }
      object._withUnsafeGuaranteedRef {
        sum += Double(bitPattern: $0.weight)
        current = $0.next
      }
    }
    return sum
  }

  mutating func rewire(_ workload: HeapWorkload) {
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      let other = Self.value(objects[chain[workload.rewireTargets[position]]])
      objects[chain[position]]._withUnsafeGuaranteedRef { $0.other = other }
    }
  }

  mutating func dropHalf(objectCount: Int) {
    var current = root
    for _ in 0..<objectCount / 2 {
      guard let survivor = Self.object(current) else { break }
      survivor._withUnsafeGuaranteedRef { object in
        let skipped = Self.object(object.next)
        object.next = skipped?._withUnsafeGuaranteedRef { $0.next } ?? Self.undefined
        object.other = current
        current = object.next
      }
    }
  }

  mutating func collect() -> Int {
    let live = mark()
    objects.removeAll { object in
      let survives = object._withUnsafeGuaranteedRef { candidate in
        defer { candidate.marked = false }
        return candidate.marked
      }
      if !survives { object.release() }
      return !survives
    }
    return live
  }

  mutating func trace() -> Int {
    let live = mark()
    for object in objects { object._withUnsafeGuaranteedRef { $0.marked = false } }
    return live
  }

  mutating func teardown() {
    for object in objects { object.release() }
    objects = []
    root = Self.undefined
  }

  private func mark() -> Int {
    var gray: [UInt64] = [root]
    var live = 0
    while let value = gray.popLast() {
      guard let object = Self.object(value) else { continue }
      object._withUnsafeGuaranteedRef { candidate in
        guard !candidate.marked else { return }
        candidate.marked = true
        live += 1
        gray.append(candidate.next)
        gray.append(candidate.other)
      }
    }
    return live
  }
}
