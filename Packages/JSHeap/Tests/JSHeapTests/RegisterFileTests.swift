import Testing

@testable import JSHeap

/// The root stack used as the interpreter's register file.
@Suite struct RegisterFileTests {
  @Test(arguments: policies)
  func registersAreRoots(_ policy: CollectionPolicy) {
    var heap = JSHeap(policy: policy)
    let base = heap.registerCount
    heap.pushRegisters(3)
    #expect(heap.registerCount == base + 3)
    #expect(heap[register: base + 2] == .undefined)
    heap[register: base + 1] = .object(heap.makeObject(prototype: nil))
    heap.collectGarbageIfDue()
    #expect(heap.statistics.objects == 1)
    heap.truncateRegisters(to: base)
    heap.collectGarbage()
    #expect(heap.statistics.objects == 0)
  }

  @Test func rootScopesSitAboveFrames() {
    var heap = JSHeap()
    heap.pushRegisters(2)
    let scope = heap.openRootScope()
    let root = heap.root(.number(5))
    #expect(heap[register: 2] == .number(5))
    #expect(heap[root] == .number(5))
    heap.closeRootScope(scope)
    #expect(heap.registerCount == 2)
  }
}
