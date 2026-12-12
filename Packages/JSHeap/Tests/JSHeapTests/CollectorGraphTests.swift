import Testing

@testable import JSHeap

@Suite struct CollectorGraphTests {
  /// Makes `count` objects, each pointing at the next through property
  /// `next`, the last pointing back at the first. Returns the first.
  func makeCycle(_ count: Int, in heap: inout JSHeap) throws -> JSObject {
    let next = heap.propertyKey("next")
    let first = heap.makeObject(prototype: nil)
    var previous = first
    for _ in 1..<count {
      let object = heap.makeObject(prototype: nil)
      try heap.createDataProperty(previous, next, .object(object))
      previous = object
    }
    try heap.createDataProperty(previous, next, .object(first))
    return first
  }

  @Test func anUnreachableCycleIsCollected() throws {
    var heap = JSHeap()
    _ = try makeCycle(1_000, in: &heap)
    #expect(
      heap.statistics
        == HeapStatistics(objects: 1_000, strings: 1, symbols: 0, bigInts: 0, collections: 0))
    heap.collectGarbage()
    // The atom "next" lives on in the shape that uses it.
    #expect(
      heap.statistics
        == HeapStatistics(objects: 0, strings: 1, symbols: 0, bigInts: 0, collections: 1))
  }

  @Test func aReachableCycleSurvivesWhole() throws {
    var heap = JSHeap()
    let first = try makeCycle(1_000, in: &heap)
    let persistent = heap.makePersistentRoot(.object(first))
    heap.collectGarbage()
    #expect(heap.objects.liveCount == 1_000)
    heap.releasePersistentRoot(persistent)
    heap.collectGarbage()
    #expect(heap.objects.liveCount == 0)
  }

  @Test func aDeepChainDoesNotOverflowTheStack() throws {
    var heap = JSHeap()
    let depth = 200_000
    let scope = heap.openRootScope()
    var tail = heap.makeObject(prototype: nil)
    let root = heap.root(.object(tail))
    for _ in 0..<depth {
      tail = heap.makeObject(prototype: tail)
      heap[root] = .object(tail)
    }
    heap.collectGarbage()
    #expect(heap.objects.liveCount == depth + 1)
    heap.closeRootScope(scope)
    heap.collectGarbage()
    #expect(heap.objects.liveCount == 0)
  }

  @Test func everyKindOfReferenceIsTraced() throws {
    var heap = JSHeap(policy: .stress)
    let holder = heap.rootedObject(prototype: heap.makeObject(prototype: nil))
    let symbolKey = PropertyKey.symbol(heap.makeSymbol(description: heap.makeString("key")))
    try heap.createDataProperty(holder, symbolKey, .string(heap.makeString("by symbol")))
    try heap.createDataProperty(holder, .index(7), .object(heap.makeObject(prototype: nil)))
    try heap.defineOwnProperty(
      holder, .index(9), PropertyDescriptor(getter: .object(heap.makeObject(prototype: nil))))
    try heap.defineOwnProperty(
      holder, heap.propertyKey("accessor"),
      PropertyDescriptor(setter: .object(heap.makeObject(prototype: nil)), configurable: true))
    heap.collectGarbageIfDue()
    #expect(heap.objects.liveCount == 5)
    #expect(heap.delete(holder, heap.propertyKey("accessor")) == true)
    heap.collectGarbageIfDue()
    #expect(heap.objects.liveCount == 4)
    #expect(heap.value(holder, symbolKey)?.isString == true)
  }

  @Test func memoryStaysBoundedUnderAllocation() throws {
    var heap = JSHeap(
      policy: CollectionPolicy(
        minimumAllocationsBetweenCollections: 1_000, collectsAtEverySafepoint: false)
    )
    let scope = heap.openRootScope()
    let kept = heap.root(.undefined)
    let next = heap.propertyKey("next")
    for round in 0..<200_000 {
      let object = heap.makeObject(prototype: nil)
      try heap.createDataProperty(object, next, heap[kept])
      // Keep a chain of at most 100 objects alive; drop the rest.
      heap[kept] = round.isMultiple(of: 100) ? .undefined : .object(object)
      heap.collectGarbageIfDue()
    }
    #expect(heap.collectionCount > 100)
    #expect(heap.objects.rows.count < 3_000)
    heap.closeRootScope(scope)
  }

  @Test func aWeakReferenceToAnObjectIsCleared() {
    var heap = JSHeap()
    let object = heap.makeObject(prototype: nil)
    let weak = heap.makeWeakReference(to: .object(object))
    let persistent = heap.makePersistentRoot(.object(object))
    heap.collectGarbage()
    #expect(heap.target(of: weak) == .object(object))
    heap.releasePersistentRoot(persistent)
    heap.collectGarbage()
    #expect(heap.target(of: weak) == nil)
    heap.releaseWeakReference(weak)
  }

  struct TreeTracer: HostTracer {
    var wrappersByTree: [UInt64: [JSValue]] = [:]
    var liveTrees: Set<UInt64> = []

    mutating func trace(_ object: JSObject, hostData: UInt64, marker: inout HostMarker) {
      let tree = hostData / 1_000
      guard liveTrees.insert(tree).inserted else { return }
      for wrapper in wrappersByTree[tree] ?? [] { marker.mark(wrapper) }
    }
  }

  /// The plan in AGENT.md for DOM wrappers: host data names a node, and one
  /// live wrapper keeps every wrapper of its tree alive.
  @Test func theHostTracerKeepsAWrappersTreeAlive() {
    var heap = JSHeap()
    var tracer = TreeTracer()
    var weakWrappers: [WeakReference] = []
    for node in [1_001, 1_002, 1_003, 2_001] as [UInt64] {
      let wrapper = heap.makeObject(prototype: nil)
      heap.setHostData(node, of: wrapper)
      tracer.wrappersByTree[node / 1_000, default: []].append(.object(wrapper))
      weakWrappers.append(heap.makeWeakReference(to: .object(wrapper)))
    }
    let held = heap.makePersistentRoot(tracer.wrappersByTree[1]?[1] ?? .undefined)
    heap.collectGarbage(hostTracer: &tracer)
    #expect(tracer.liveTrees == [1])
    #expect(weakWrappers.map { heap.target(of: $0) != nil } == [true, true, true, false])
    heap.releasePersistentRoot(held)
  }

  @Test func hostDataDiesWithItsObject() {
    var heap = JSHeap()
    let object = heap.makeObject(prototype: nil)
    heap.setHostData(42, of: object)
    #expect(heap.hostData(of: object) == 42)
    heap.collectGarbage()
    #expect(heap.hostData.isEmpty)
  }
}
