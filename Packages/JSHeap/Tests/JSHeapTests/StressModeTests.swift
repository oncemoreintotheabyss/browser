import Testing

@testable import JSHeap

/// What the stress mode is for: a value held across a safepoint without a
/// root names a dead row, which stays dead, so the next access trips the
/// dead-cell assertion instead of reading whatever was allocated there later.
///
/// The trap itself is not tested here: a crashing child process under
/// `swift test` hangs instead of failing on this machine.
@Suite struct StressModeTests {
  @Test func aValueWithoutARootNamesADeadRowThatStaysDead() {
    var heap = JSHeap(policy: .stress)
    let object = heap.makeObject(prototype: nil)
    heap.collectGarbageIfDue()
    let isLive = heap.objects.isLive(object.index)
    #expect(!isLive)
    let next = heap.makeObject(prototype: nil)
    #expect(next != object)
    let stillDead = heap.objects.isLive(object.index)
    #expect(!stillDead)
  }

  @Test func theSameCodeWithARootIsFine() {
    var heap = JSHeap(policy: .stress)
    let object = heap.makeObject(prototype: nil)
    _ = heap.root(.object(object))
    heap.collectGarbageIfDue()
    #expect(heap.getPrototypeOf(object) == nil)
  }
}
