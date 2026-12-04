import JSHeap

/// Not a candidate: the real `JSHeap`, driven through its public API from
/// another module, as the interpreter will drive it. Properties are found by
/// key through the shape on every access, with no inline cache, so this row
/// shows what the internal methods cost on top of the storage.
struct PublicAPIHeap: HeapCandidate, ~Copyable {
  static let title = "JSHeap through its public API"
  static let unsafeLines = 0

  var heap = JSHeap()
  var keys: [PropertyKey] = []
  var bySerial: [JSObject] = []
  var root: PersistentRoot?

  init() {
    keys = ["weight", "next", "other", "serial"].map { heap.propertyKey($0) }
  }

  func number(_ object: JSObject, _ slot: Int) -> Double {
    if case .value(let value) = heap.get(object, keys[slot]) { return value.number ?? 0 }
    return 0
  }

  func reference(_ object: JSObject, _ slot: Int) -> JSObject? {
    if case .value(let value) = heap.get(object, keys[slot]) { return value.object }
    return nil
  }

  mutating func store(_ value: JSValue, _ object: JSObject, _ slot: Int) {
    _ = try? heap.set(object, keys[slot], value)
  }

  mutating func build(_ workload: HeapWorkload) {
    bySerial.reserveCapacity(workload.objectCount)
    for serial in 0..<workload.objectCount {
      let object = heap.makeObject(prototype: nil)
      store(.number(workload.weight(ofSerial: serial)), object, Slot.weight)
      store(.undefined, object, Slot.next)
      store(.undefined, object, Slot.other)
      store(.number(Double(serial)), object, Slot.serial)
      bySerial.append(object)
    }
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      let object = bySerial[chain[position]]
      store(.object(bySerial[chain[(position + 1) % workload.objectCount]]), object, Slot.next)
      store(.object(bySerial[chain[workload.initialOthers[position]]]), object, Slot.other)
    }
    root = heap.makePersistentRoot(.object(bySerial[chain[0]]))
  }

  func chase(steps: Int) -> Double {
    var sum = 0.0
    var current = root.flatMap { heap.value(of: $0).object }
    for _ in 0..<steps {
      guard let object = current else { break }
      sum += number(object, Slot.weight)
      current = reference(object, Slot.next)
    }
    return sum
  }

  mutating func rewire(_ workload: HeapWorkload) {
    let chain = workload.chain
    for position in 0..<workload.objectCount {
      store(
        .object(bySerial[chain[workload.rewireTargets[position]]]), bySerial[chain[position]],
        Slot.other)
    }
    bySerial = []
  }

  mutating func dropHalf(objectCount: Int) {
    var current = root.flatMap { heap.value(of: $0).object }
    for _ in 0..<objectCount / 2 {
      guard let survivor = current, let skipped = reference(survivor, Slot.next) else { break }
      let next = reference(skipped, Slot.next)
      store(next.map(JSValue.object) ?? .undefined, survivor, Slot.next)
      store(.object(survivor), survivor, Slot.other)
      current = next
    }
  }

  mutating func collect() -> Int {
    heap.collectGarbage()
    return heap.statistics.objects
  }

  /// The real heap does not mark without sweeping, so this is a full
  /// collection that finds nothing to free.
  mutating func trace() -> Int {
    collect()
  }

  mutating func teardown() {
    heap = JSHeap()
    root = nil
  }
}
