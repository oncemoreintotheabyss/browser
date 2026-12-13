import Testing

@testable import JSHeap

/// OrdinaryGet (10.1.8.1), OrdinarySet (10.1.9.1),
/// OrdinarySetWithOwnDescriptor (10.1.9.2), OrdinaryHasProperty (10.1.7.1).
@Suite struct GetSetTests {
  @Test(arguments: policies)
  func getFollowsThePrototypeChain(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let prototype = heap.rootedObject()
    let object = heap.rootedObject(prototype: prototype)
    let inherited = heap.propertyKey("inherited")
    let missing = heap.propertyKey("missing")
    try heap.createDataProperty(prototype, inherited, heap.rootedString("from the prototype"))
    heap.collectGarbageIfDue()
    let found = heap.value(object, inherited)
    #expect(
      found.flatMap(\.string).map { heap.repairedSwiftString(of: $0) } == "from the prototype")
    #expect(heap.get(object, missing) == .value(.undefined))
    #expect(heap.hasProperty(object, inherited) == .completed(true))
    #expect(heap.hasProperty(object, missing) == .completed(false))
  }

  @Test func getReturnsTheGetterToCall() throws {
    var heap = JSHeap()
    let prototype = heap.rootedObject()
    let object = heap.rootedObject(prototype: prototype)
    let getter = JSValue.object(heap.rootedObject())
    let key = heap.propertyKey("x")
    let noGetter = heap.propertyKey("y")
    try heap.defineOwnProperty(prototype, key, PropertyDescriptor(getter: getter))
    try heap.defineOwnProperty(prototype, noGetter, PropertyDescriptor(setter: getter))
    #expect(heap.get(object, key) == .callGetter(getter, receiver: .object(object)))
    #expect(
      heap.get(object, key, receiver: .number(1)) == .callGetter(getter, receiver: .number(1)))
    #expect(heap.get(object, noGetter) == .value(.undefined))
  }

  @Test(arguments: policies)
  func setCreatesAnOwnPropertyOnTheReceiver(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let prototype = heap.rootedObject()
    let object = heap.rootedObject(prototype: prototype)
    let key = heap.propertyKey("x")
    try heap.createDataProperty(prototype, key, .number(1))
    #expect(try heap.set(object, key, heap.rootedString("own")) == .completed(true))
    heap.collectGarbageIfDue()
    #expect(heap.getOwnProperty(object, key)?.value?.isString == true)
    #expect(heap.getOwnProperty(prototype, key)?.value == .number(1))
  }

  @Test func setRefusesAnInheritedReadOnlyProperty() throws {
    var heap = JSHeap()
    let prototype = heap.rootedObject()
    let object = heap.rootedObject(prototype: prototype)
    let key = heap.propertyKey("x")
    try heap.defineOwnProperty(prototype, key, .data(.number(1), writable: false))
    #expect(try heap.set(object, key, .number(2)) == .completed(false))
    #expect(heap.getOwnProperty(object, key) == nil)
  }

  @Test func setReturnsTheSetterToCall() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let setter = JSValue.object(heap.rootedObject())
    let key = heap.propertyKey("x")
    let noSetter = heap.propertyKey("y")
    try heap.defineOwnProperty(object, key, PropertyDescriptor(setter: setter))
    try heap.defineOwnProperty(object, noSetter, PropertyDescriptor(getter: setter))
    #expect(try heap.set(object, key, .number(1)) == .callSetter(setter, receiver: .object(object)))
    #expect(try heap.set(object, noSetter, .number(1)) == .completed(false))
  }

  @Test func setOnAPrimitiveReceiverFails() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    #expect(try heap.set(object, key, .number(1), receiver: .number(5)) == .completed(false))
  }

  @Test func setOnAnotherReceiverDefinesOrUpdatesThere() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let receiver = heap.rootedObject()
    let key = heap.propertyKey("x")
    #expect(try heap.set(object, key, .number(1), receiver: .object(receiver)) == .completed(true))
    #expect(heap.getOwnProperty(receiver, key) == .data(.number(1)))
    #expect(heap.getOwnProperty(object, key) == nil)
    try heap.defineOwnProperty(receiver, key, .data(.number(1), writable: true, enumerable: false))
    #expect(try heap.set(object, key, .number(2), receiver: .object(receiver)) == .completed(true))
    #expect(heap.getOwnProperty(receiver, key) == .data(.number(2), enumerable: false))
  }

  @Test func setFailsWhenTheReceiverHasAnAccessorOrReadOnlyProperty() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let receiver = heap.rootedObject()
    let accessor = heap.propertyKey("accessor")
    let readOnly = heap.propertyKey("readOnly")
    try heap.defineOwnProperty(
      receiver, accessor, PropertyDescriptor(getter: .undefined, configurable: true))
    try heap.defineOwnProperty(receiver, readOnly, .data(.number(1), writable: false))
    #expect(
      try heap.set(object, accessor, .number(2), receiver: .object(receiver)) == .completed(false))
    #expect(
      try heap.set(object, readOnly, .number(2), receiver: .object(receiver)) == .completed(false))
  }

  @Test func setOnANonExtensibleObjectFailsForNewKeys() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    try heap.createDataProperty(object, key, .number(1))
    heap.preventExtensions(object)
    #expect(try heap.set(object, key, .number(2)) == .completed(true))
    #expect(try heap.set(object, heap.propertyKey("y"), .number(2)) == .completed(false))
  }
}
