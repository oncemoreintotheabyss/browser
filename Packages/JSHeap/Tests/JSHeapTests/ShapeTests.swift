import Testing

@testable import JSHeap

@Suite struct ShapeTests {
  mutating func build(_ names: [String], in heap: inout JSHeap) throws -> JSObject {
    let object = heap.rootedObject()
    for (number, name) in names.enumerated() {
      try heap.createDataProperty(object, heap.propertyKey(name), .number(Double(number)))
    }
    return object
  }

  @Test mutating func objectsBuiltAlikeShareAShape() throws {
    var heap = JSHeap()
    let first = try build(["x", "y", "z"], in: &heap)
    let second = try build(["x", "y", "z"], in: &heap)
    let other = try build(["y", "x", "z"], in: &heap)
    #expect(heap.shape(of: first) != nil)
    #expect(heap.shape(of: first) == heap.shape(of: second))
    #expect(heap.shape(of: first) != heap.shape(of: other))
  }

  @Test(arguments: policies)
  mutating func slotsPastTheInlineOnesHoldTheirValues(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let names = (0..<20).map { "property\($0)" }
    let object = try build(names, in: &heap)
    heap.collectGarbageIfDue()
    for (number, name) in names.enumerated() {
      #expect(heap.value(object, heap.propertyKey(name)) == .number(Double(number)))
    }
    #expect(heap.keyNames(object) == names)
  }

  @Test mutating func accessorsTakeTwoSlots() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let getter = JSValue.object(heap.rootedObject())
    let setter = JSValue.object(heap.rootedObject())
    for name in ["a", "b", "c"] {
      try heap.defineOwnProperty(
        object, heap.propertyKey(name), PropertyDescriptor(getter: getter, setter: setter))
    }
    try heap.createDataProperty(object, heap.propertyKey("d"), .number(4))
    #expect(heap.shape(of: object) != nil)
    #expect(
      heap.getOwnProperty(object, heap.propertyKey("b"))
        == PropertyDescriptor(
          getter: getter, setter: setter, enumerable: false, configurable: false))
    #expect(heap.value(object, heap.propertyKey("d")) == .number(4))
  }

  @Test mutating func deletingGoesToDictionaryMode() throws {
    var heap = JSHeap()
    let object = try build(["a", "b", "c", "d", "e"], in: &heap)
    heap.delete(object, heap.propertyKey("b"))
    #expect(heap.shape(of: object) == nil)
    #expect(heap.keyNames(object) == ["a", "c", "d", "e"])
    #expect(heap.value(object, heap.propertyKey("e")) == .number(4))
  }

  @Test mutating func changingAttributesGoesToDictionaryMode() throws {
    var heap = JSHeap()
    let object = try build(["a", "b"], in: &heap)
    try heap.defineOwnProperty(object, heap.propertyKey("a"), PropertyDescriptor(writable: false))
    #expect(heap.shape(of: object) == nil)
    #expect(
      heap.getOwnProperty(object, heap.propertyKey("a")) == .data(.number(0), writable: false))
  }

  @Test mutating func manyPropertiesGoToDictionaryMode() throws {
    var heap = JSHeap()
    let names = (0..<(ShapeTree.maximumProperties + 6)).map { "p\($0)" }
    let object = try build(names, in: &heap)
    #expect(heap.shape(of: object) == nil)
    #expect(heap.keyNames(object) == names)
    #expect(heap.value(object, heap.propertyKey("p69")) == .number(69))
  }

  @Test mutating func valuesChangeInPlaceWithoutANewShape() throws {
    var heap = JSHeap()
    let object = try build(["a", "b", "c", "d", "e", "f"], in: &heap)
    let shape = heap.shape(of: object)
    _ = try heap.set(object, heap.propertyKey("f"), .number(60))
    #expect(heap.shape(of: object) == shape)
    #expect(heap.value(object, heap.propertyKey("f")) == .number(60))
  }
}
