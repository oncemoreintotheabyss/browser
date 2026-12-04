/// Candidate: every object is a Swift class and every reference is a strong
/// reference, so ARC frees acyclic garbage the moment it becomes garbage. A
/// backup collector reclaims cycles.
///
/// Swift does not expose reference counts, so the backup collector cannot do
/// what CPython's does (subtract internal references from the count to find
/// objects held from outside). It has to know its roots, which makes it a
/// tracing collector that runs on top of ARC: it marks from the roots and
/// clears the fields of every unmarked object it still knows about, and ARC
/// then frees them. Objects find their way out of the registry in `deinit`.
///
/// This is the best case for classes: the four properties are stored fields.
/// A real engine needs a variable number of slots, which costs a second
/// allocation or tail allocation on top of this.
struct ARCClassHeap: HeapCandidate {
  static let title = "ARC classes, tracing cycle collector"
  static let unsafeLines = 4

  enum Value {
    case number(Double)
    case object(Object)
    case undefined

    var object: Object? {
      if case .object(let object) = self { return object }
      return nil
    }
  }

  final class Registry {
    var entries: [Unmanaged<Object>?] = []
  }

  final class Object {
    var weight = Value.undefined
    var next = Value.undefined
    var other = Value.undefined
    var serial = Value.undefined
    var marked = false
    let slot: Int
    unowned(unsafe) let registry: Registry

    init(registry: Registry) {
      self.registry = registry
      slot = registry.entries.count
      registry.entries.append(nil)
    }

    deinit {
      registry.entries[slot] = nil
    }

    func clear() {
      weight = .undefined
      next = .undefined
      other = .undefined
      serial = .undefined
    }
  }

  let registry = Registry()
  var root: Object?
  var bySerial: [Object] = []

  init() {}

  mutating func build(_ workload: HeapWorkload) {
    bySerial.reserveCapacity(workload.objectCount)
    for serial in 0..<workload.objectCount {
      let object = Object(registry: registry)
      registry.entries[object.slot] = Unmanaged.passUnretained(object)
      object.weight = .number(workload.weight(ofSerial: serial))
      object.serial = .number(Double(serial))
      bySerial.append(object)
    }
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      let object = bySerial[chain[position]]
      object.next = .object(bySerial[chain[(position + 1) % workload.objectCount]])
      object.other = .object(bySerial[chain[workload.initialOthers[position]]])
    }
    root = bySerial[chain[0]]
  }

  func chase(steps: Int) -> Double {
    var sum = 0.0
    var current = root
    for _ in 0..<steps {
      guard let object = current else { break }
      if case .number(let weight) = object.weight { sum += weight }
      current = object.next.object
    }
    return sum
  }

  mutating func rewire(_ workload: HeapWorkload) {
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      bySerial[chain[position]].other = .object(bySerial[chain[workload.rewireTargets[position]]])
    }
    // From here on the heap alone keeps objects alive.
    bySerial = []
  }

  mutating func dropHalf(objectCount: Int) {
    var current = root
    for _ in 0..<objectCount / 2 {
      guard let survivor = current, let skipped = survivor.next.object else { break }
      survivor.next = skipped.next
      survivor.other = .object(survivor)
      current = survivor.next.object
    }
  }

  mutating func collect() -> Int {
    let live = mark()
    // By index, not by iterator: clearing one object's fields lets ARC free
    // others, whose `deinit` empties their entries as we go.
    var index = 0
    while index < registry.entries.count {
      if let object = registry.entries[index]?.takeUnretainedValue() {
        if object.marked { object.marked = false } else { object.clear() }
      }
      index += 1
    }
    return live
  }

  mutating func trace() -> Int {
    let live = mark()
    for case let entry? in registry.entries { entry.takeUnretainedValue().marked = false }
    return live
  }

  mutating func teardown() {
    root = nil
    var index = 0
    while index < registry.entries.count {
      registry.entries[index]?.takeUnretainedValue().clear()
      index += 1
    }
  }

  private func mark() -> Int {
    guard let root else { return 0 }
    var gray = [root]
    root.marked = true
    var live = 0
    while let object = gray.popLast() {
      live += 1
      if let child = object.next.object, !child.marked {
        child.marked = true
        gray.append(child)
      }
      if let child = object.other.object, !child.marked {
        child.marked = true
        gray.append(child)
      }
    }
    return live
  }
}
