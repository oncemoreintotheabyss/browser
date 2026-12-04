import Testing

@testable import JSHeap

@Suite struct CollectorRootTests {
  @Test func anUnrootedStringIsCollected() {
    var heap = JSHeap()
    _ = heap.makeString("garbage")
    #expect(heap.strings.liveCount == 1)
    heap.collectGarbage()
    #expect(heap.strings.liveCount == 0)
  }

  @Test func theRootStackKeepsValuesAlive() {
    var heap = JSHeap()
    let scope = heap.openRootScope()
    let root = heap.root(.string(heap.makeString("kept")))
    _ = heap.makeString("dropped")
    heap.collectGarbage()
    #expect(heap.strings.liveCount == 1)
    let kept = heap[root].string
    #expect(kept.map { heap.repairedSwiftString(of: $0) } == "kept")
    heap.closeRootScope(scope)
    heap.collectGarbage()
    #expect(heap.strings.liveCount == 0)
  }

  @Test func rootScopesNest() {
    var heap = JSHeap()
    let outer = heap.openRootScope()
    _ = heap.root(.string(heap.makeString("outer")))
    let inner = heap.openRootScope()
    _ = heap.root(.string(heap.makeString("inner")))
    heap.closeRootScope(inner)
    heap.collectGarbage()
    #expect(heap.strings.liveCount == 1)
    heap.closeRootScope(outer)
  }

  @Test func aRootCanBeOverwritten() {
    var heap = JSHeap()
    let scope = heap.openRootScope()
    let root = heap.root(.string(heap.makeString("first")))
    heap[root] = .string(heap.makeString("second"))
    heap.collectGarbage()
    #expect(heap.strings.liveCount == 1)
    heap.closeRootScope(scope)
  }

  @Test func aSymbolKeepsItsDescriptionAlive() {
    var heap = JSHeap()
    let description = heap.makeString("described")
    let persistent = heap.makePersistentRoot(.symbol(heap.makeSymbol(description: description)))
    heap.collectGarbage()
    #expect(heap.strings.liveCount == 1)
    #expect(heap.symbols.liveCount == 1)
    heap.releasePersistentRoot(persistent)
    heap.collectGarbage()
    #expect(heap.strings.liveCount == 0)
    #expect(heap.symbols.liveCount == 0)
  }

  @Test func aPersistentRootLastsUntilReleased() {
    var heap = JSHeap()
    let persistent = heap.makePersistentRoot(.string(heap.makeString("held")))
    heap.collectGarbage()
    heap.collectGarbage()
    #expect(heap.value(of: persistent).isString)
    #expect(heap.strings.liveCount == 1)
    heap.releasePersistentRoot(persistent)
    heap.collectGarbage()
    #expect(heap.strings.liveCount == 0)
  }

  @Test func aWeakReferenceDoesNotKeepItsTargetAlive() {
    var heap = JSHeap()
    let weak = heap.makeWeakReference(to: .symbol(heap.makeSymbol(description: nil)))
    #expect(heap.target(of: weak)?.isSymbol == true)
    heap.collectGarbage()
    #expect(heap.target(of: weak) == nil)
    heap.releaseWeakReference(weak)
  }

  @Test func aWeakReferenceFollowsALiveTarget() {
    var heap = JSHeap()
    let symbol = JSValue.symbol(heap.makeSymbol(description: nil))
    let persistent = heap.makePersistentRoot(symbol)
    let weak = heap.makeWeakReference(to: symbol)
    heap.collectGarbage()
    #expect(heap.target(of: weak) == symbol)
    heap.releasePersistentRoot(persistent)
    heap.releaseWeakReference(weak)
  }

  @Test func aDeadAtomLeavesTheAtomTable() {
    var heap = JSHeap()
    let first = heap.atom("transient")
    heap.collectGarbage()
    #expect(heap.atoms.isEmpty)
    let persistent = heap.makePersistentRoot(.string(heap.atom("transient")))
    #expect(heap.atoms.count == 1)
    let again = heap.atom("transient")
    #expect(heap.value(of: persistent) == .string(again))
    _ = first
    heap.releasePersistentRoot(persistent)
  }
}
