import Testing

@testable import JSHeap

/// [[GetPrototypeOf]] (10.1.1), OrdinarySetPrototypeOf (10.1.2.1),
/// OrdinaryIsExtensible (10.1.3.1), OrdinaryPreventExtensions (10.1.4.1).
@Suite struct PrototypeTests {
  @Test(arguments: policies)
  func aNewObjectHasTheGivenPrototype(_ policy: CollectionPolicy) {
    var heap = JSHeap(policy: policy)
    let prototype = heap.rootedObject()
    let object = heap.rootedObject(prototype: prototype)
    heap.collectGarbageIfDue()
    #expect(heap.getPrototypeOf(object) == prototype)
    #expect(heap.getPrototypeOf(prototype) == nil)
  }

  @Test(arguments: policies)
  func settingThePrototypeChangesIt(_ policy: CollectionPolicy) {
    var heap = JSHeap(policy: policy)
    let object = heap.rootedObject()
    let prototype = heap.rootedObject()
    #expect(heap.setPrototypeOf(object, to: prototype) == true)
    heap.collectGarbageIfDue()
    #expect(heap.getPrototypeOf(object) == prototype)
    #expect(heap.setPrototypeOf(object, to: nil) == true)
    #expect(heap.getPrototypeOf(object) == nil)
  }

  @Test func theNewPrototypeKeepsItsTargetAlive() {
    var heap = JSHeap(policy: .stress)
    let object = heap.rootedObject()
    let prototype = heap.makeObject(prototype: nil)
    _ = heap.setPrototypeOf(object, to: prototype)
    heap.collectGarbageIfDue()
    #expect(heap.getPrototypeOf(object) == prototype)
    #expect(heap.objects.isLive(prototype.index))
  }

  @Test func aCycleIsRefused() {
    var heap = JSHeap()
    let first = heap.rootedObject()
    let second = heap.rootedObject(prototype: first)
    let third = heap.rootedObject(prototype: second)
    #expect(heap.setPrototypeOf(first, to: third) == false)
    #expect(heap.setPrototypeOf(first, to: first) == false)
    #expect(heap.getPrototypeOf(first) == nil)
  }

  @Test func aNonExtensibleObjectKeepsItsPrototype() {
    var heap = JSHeap()
    let prototype = heap.rootedObject()
    let object = heap.rootedObject(prototype: prototype)
    #expect(heap.isExtensible(object) == true)
    #expect(heap.preventExtensions(object) == true)
    #expect(heap.isExtensible(object) == false)
    #expect(heap.setPrototypeOf(object, to: prototype) == true)
    #expect(heap.setPrototypeOf(object, to: nil) == false)
    #expect(heap.getPrototypeOf(object) == prototype)
  }
}
