import Testing

@testable import JSHeap

@Suite struct CollectionPolicyTests {
  @Test func aCollectionIsDueAfterTheMinimumAllocations() {
    var heap = JSHeap(
      policy: CollectionPolicy(
        minimumAllocationsBetweenCollections: 10, collectsAtEverySafepoint: false)
    )
    for _ in 0..<9 { _ = heap.makeString("x") }
    heap.collectGarbageIfDue()
    #expect(heap.collectionCount == 0)
    _ = heap.makeString("x")
    heap.collectGarbageIfDue()
    #expect(heap.collectionCount == 1)
    #expect(heap.strings.liveCount == 0)
  }

  @Test func survivorsRaiseTheNextThreshold() {
    var heap = JSHeap(
      policy: CollectionPolicy(
        minimumAllocationsBetweenCollections: 10, collectsAtEverySafepoint: false)
    )
    let scope = heap.openRootScope()
    for _ in 0..<40 { _ = heap.root(.string(heap.makeString("kept"))) }
    heap.collectGarbageIfDue()
    #expect(heap.collectionCount == 1)
    for _ in 0..<39 { _ = heap.makeString("x") }
    heap.collectGarbageIfDue()
    #expect(heap.collectionCount == 1)
    _ = heap.makeString("x")
    heap.collectGarbageIfDue()
    #expect(heap.collectionCount == 2)
    heap.closeRootScope(scope)
  }

  @Test func stressModeCollectsAtEverySafepoint() {
    var heap = JSHeap(policy: .stress)
    heap.collectGarbageIfDue()
    heap.collectGarbageIfDue()
    #expect(heap.collectionCount == 2)
  }

  @Test func stressModeNeverReusesARow() {
    var heap = JSHeap(policy: .stress)
    let first = heap.makeString("first")
    heap.collectGarbageIfDue()
    let second = heap.makeString("second")
    #expect(first != second)
    #expect(!heap.strings.isLive(first.index))
  }

  @Test func theStandardModeReusesRows() {
    var heap = JSHeap()
    let first = heap.makeString("first")
    heap.collectGarbage()
    let second = heap.makeString("second")
    #expect(first == second)
  }
}
