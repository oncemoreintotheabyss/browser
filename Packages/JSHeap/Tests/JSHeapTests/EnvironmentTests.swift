import Testing

@testable import JSHeap

/// Environments for captured bindings, and CopyEnvironment from
/// CreatePerIterationEnvironment (14.7.4.4).
@Suite struct EnvironmentTests {
  @Test(arguments: policies)
  func slotsHoldValuesAcrossCollections(_ policy: CollectionPolicy) {
    var heap = JSHeap(policy: policy)
    let outer = heap.makeEnvironment(parent: nil, slotCount: 1)
    let inner = heap.makeEnvironment(parent: outer, slotCount: 6, initialValue: .empty)
    _ = heap.root(.object(inner))
    let string = heap.makeString("captured")
    heap.setEnvironmentSlot(5, of: inner, to: .string(string))
    heap.setEnvironmentSlot(0, of: outer, to: .number(3))
    heap.collectGarbageIfDue()
    #expect(heap.environmentSlot(0, of: inner).isEmpty)
    #expect(heap.environmentSlot(4, of: inner).isEmpty)
    #expect(heap.environmentSlot(5, of: inner) == .string(string))
    #expect(heap.parent(ofEnvironment: inner) == outer)
    #expect(heap.parent(ofEnvironment: outer) == nil)
    #expect(heap.environmentSlot(0, of: outer) == .number(3))
    #expect(heap.repairedSwiftString(of: string) == "captured")
  }

  @Test(arguments: policies)
  func copiesAreIndependent(_ policy: CollectionPolicy) {
    var heap = JSHeap(policy: policy)
    let parent = heap.makeEnvironment(parent: nil, slotCount: 0)
    let original = heap.makeEnvironment(parent: parent, slotCount: 6)
    _ = heap.root(.object(original))
    heap.setEnvironmentSlot(0, of: original, to: .number(1))
    heap.setEnvironmentSlot(5, of: original, to: .number(2))
    let copy = heap.copyEnvironment(original)
    _ = heap.root(.object(copy))
    heap.setEnvironmentSlot(0, of: copy, to: .number(10))
    heap.setEnvironmentSlot(5, of: copy, to: .number(20))
    heap.collectGarbageIfDue()
    #expect(heap.environmentSlot(0, of: original) == .number(1))
    #expect(heap.environmentSlot(5, of: original) == .number(2))
    #expect(heap.environmentSlot(0, of: copy) == .number(10))
    #expect(heap.environmentSlot(5, of: copy) == .number(20))
    #expect(heap.parent(ofEnvironment: copy) == parent)
  }

  @Test func environmentsAreNotFunctions() {
    var heap = JSHeap()
    let environment = heap.makeEnvironment(parent: nil, slotCount: 1)
    #expect(heap.typeOf(.object(environment)) == .object)
    let callable = heap.isCallable(.object(environment))
    #expect(!callable)
    let key = heap.propertyKey("x")
    #expect(heap.cacheableProperty(environment, key) == nil)
  }
}
