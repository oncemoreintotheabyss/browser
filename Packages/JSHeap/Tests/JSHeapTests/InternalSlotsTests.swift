import Testing

@testable import JSHeap

/// Internal slots (ECMA-262 section 6.1.7.2) and how the collector treats
/// them: strong values, ephemerons (9.10.3), and FinalizationRegistry cells
/// (26.2).
@Suite struct InternalSlotsTests {
  @Test func anObjectHasNoInternalSlotsUntilGivenSome() {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let before = heap.internalSlots(of: object)
    #expect(before == nil)
    heap.setInternalSlots(InternalSlots(kind: 3, values: [.number(1)]), of: object)
    let kind = heap.internalSlots(of: object)?.kind
    #expect(kind == 3)
  }

  @Test func valuesInInternalSlotsLiveAsLongAsTheObject() {
    var heap = JSHeap()
    let scope = heap.openRootScope()
    let object = heap.rootedObject()
    let string = JSValue.string(heap.makeString("kept"))
    heap.setInternalSlots(InternalSlots(kind: 0, values: [string]), of: object)
    heap.collectGarbage()
    #expect(heap.strings.liveCount == 1)
    heap.closeRootScope(scope)
    heap.collectGarbage()
    #expect(heap.strings.liveCount == 0)
    #expect(heap.internalSlots.isEmpty)
  }

  @Test func anObjectMadeInADeadObjectsRowHasNoneOfItsSlotsOrHostData() {
    var heap = JSHeap()
    let scope = heap.openRootScope()
    let dead = heap.rootedObject()
    heap.setInternalSlots(InternalSlots(kind: 0), of: dead)
    heap.setHostData(7, of: dead)
    heap.closeRootScope(scope)
    heap.collectGarbage()
    let reused = heap.rootedObject()
    #expect(reused.index == dead.index)
    #expect(heap.internalSlots(of: reused) == nil)
    #expect(heap.hostData(of: reused) == nil)
    #expect(heap.internalSlots.isEmpty)
    #expect(heap.hostData.isEmpty)
  }

  @Test func clearingInternalSlotsOrHostDataRemovesThem() {
    var heap = JSHeap()
    let object = heap.rootedObject()
    heap.setInternalSlots(InternalSlots(kind: 0), of: object)
    heap.setHostData(7, of: object)
    heap.setInternalSlots(nil, of: object)
    heap.setHostData(nil, of: object)
    #expect(heap.internalSlots(of: object) == nil)
    #expect(heap.hostData(of: object) == nil)
    let missing = heap.withInternalSlots(of: object) { $0.kind }
    #expect(missing == nil)
  }

  @Test func withInternalSlotsChangesThemInPlace() {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let missing = heap.withInternalSlots(of: object) { $0.values.count }
    #expect(missing == nil)
    heap.setInternalSlots(InternalSlots(kind: 0), of: object)
    let count = heap.withInternalSlots(of: object) { slots in
      slots.values.append(.number(2))
      return slots.values.count
    }
    #expect(count == 1)
  }

  @Test func anEphemeronDiesWithItsKeyAndTakesItsValue() {
    var heap = JSHeap()
    let map = heap.rootedObject()
    let key = heap.makeObject(prototype: nil)
    let value = JSValue.string(heap.makeString("value"))
    var slots = InternalSlots(kind: 0)
    slots.ephemerons[.object(key)] = value
    heap.setInternalSlots(slots, of: map)
    heap.collectGarbage()
    #expect(heap.internalSlots(of: map)?.ephemerons.isEmpty == true)
    #expect(heap.strings.liveCount == 0)
    #expect(heap.objects.liveCount == 1)
  }

  @Test func anEphemeronWithALiveKeyKeepsItsValue() {
    var heap = JSHeap()
    let map = heap.rootedObject()
    let key = heap.rootedObject()
    var slots = InternalSlots(kind: 0)
    slots.ephemerons[.object(key)] = .string(heap.makeString("value"))
    heap.setInternalSlots(slots, of: map)
    heap.collectGarbage()
    #expect(heap.internalSlots(of: map)?.ephemerons.count == 1)
    #expect(heap.strings.liveCount == 1)
  }

  /// A value that is the key of another ephemeron makes that one live too,
  /// in a later round of marking.
  @Test func ephemeronsChain() {
    var heap = JSHeap()
    let map = heap.rootedObject()
    let first = heap.rootedObject()
    let second = heap.makeObject(prototype: nil)
    var slots = InternalSlots(kind: 0)
    slots.ephemerons[.object(second)] = .string(heap.makeString("end"))
    slots.ephemerons[.object(first)] = .object(second)
    heap.setInternalSlots(slots, of: map)
    heap.collectGarbage()
    #expect(heap.internalSlots(of: map)?.ephemerons.count == 2)
    #expect(heap.strings.liveCount == 1)
  }

  @Test func aCellWhoseTargetDiesIsFinalized() {
    var heap = JSHeap()
    let registry = heap.rootedObject()
    let target = heap.makeObject(prototype: nil)
    let token = heap.makeObject(prototype: nil)
    let held = JSValue.string(heap.makeString("held"))
    var slots = InternalSlots(kind: 0)
    slots.weakCells = [
      WeakCell(target: .object(target), heldValue: held, unregisterToken: .object(token))
    ]
    heap.setInternalSlots(slots, of: registry)
    heap.collectGarbage()
    let after = heap.internalSlots(of: registry)
    #expect(after?.weakCells.isEmpty == true)
    #expect(after?.finalized == [held])
    #expect(heap.strings.liveCount == 1)
    #expect(heap.objects.liveCount == 1)
  }

  @Test func aCellWithALiveTargetLosesOnlyItsDeadToken() {
    var heap = JSHeap()
    let registry = heap.rootedObject()
    let target = heap.rootedObject()
    let token = heap.makeObject(prototype: nil)
    var slots = InternalSlots(kind: 0)
    slots.weakCells = [
      WeakCell(target: .object(target), heldValue: .number(1), unregisterToken: .object(token))
    ]
    heap.setInternalSlots(slots, of: registry)
    heap.collectGarbage()
    let cells = heap.internalSlots(of: registry)?.weakCells
    #expect(cells?.count == 1)
    #expect(cells?.first?.unregisterToken == .undefined)
  }
}
