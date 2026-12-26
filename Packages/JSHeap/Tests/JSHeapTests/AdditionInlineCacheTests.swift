import Testing

@testable import JSHeap

/// Inline caches for a write that adds a property: the receiver's shape
/// before and after, and a prototype chain that cannot intercept the key.
@Suite struct AdditionInlineCacheTests {
  @Test func anotherObjectOfTheSameShapeGetsTheProperty() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let prototype = heap.rootedObject()
    let first = heap.rootedObject(prototype: prototype)
    let second = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableAddition(first, key)
    let cached = try #require(found)
    try heap.set(first, key, .number(1))
    let added = heap.addCachedProperty(.number(2), to: second, cached)
    #expect(added)
    #expect(heap.value(second, key) == .number(2))
    #expect(heap.shapeID(of: second) == heap.shapeID(of: first))
    #expect(heap.getOwnProperty(second, key) == .data(.number(2)))
  }

  @Test func anObjectOfAnotherShapeMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let first = heap.rootedObject()
    let second = heap.rootedObject()
    try heap.createDataProperty(second, heap.propertyKey("y"), .number(0))
    let found = heap.cacheableAddition(first, key)
    let cached = try #require(found)
    let added = heap.addCachedProperty(.number(2), to: second, cached)
    #expect(!added)
    #expect(heap.value(second, key) == .undefined)
  }

  @Test func anObjectThatCannotBeExtendedMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let object = heap.rootedObject()
    let found = heap.cacheableAddition(object, key)
    let cached = try #require(found)
    heap.preventExtensions(object)
    let added = heap.addCachedProperty(.number(1), to: object, cached)
    #expect(!added)
    #expect(heap.cacheableAddition(object, key) == nil)
  }

  @Test func aPrototypeThatGainsTheKeyMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let setter = heap.rootedObject()
    let holder = heap.rootedObject()
    let prototype = heap.rootedObject(prototype: holder)
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableAddition(object, key)
    let cached = try #require(found)
    try heap.defineOwnProperty(holder, key, PropertyDescriptor(setter: .object(setter)))
    let added = heap.addCachedProperty(.number(1), to: object, cached)
    #expect(!added)
    #expect(heap.cacheableAddition(object, key) == nil)
  }

  @Test func aReceiverWithAnotherPrototypeMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let prototype = heap.rootedObject()
    let other = heap.rootedObject()
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableAddition(object, key)
    let cached = try #require(found)
    _ = heap.setPrototypeOf(object, to: other)
    let added = heap.addCachedProperty(.number(1), to: object, cached)
    #expect(!added)
  }

  @Test func aChainThatGrowsMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let prototype = heap.rootedObject()
    let farther = heap.rootedObject()
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableAddition(object, key)
    let cached = try #require(found)
    _ = heap.setPrototypeOf(prototype, to: farther)
    let added = heap.addCachedProperty(.number(1), to: object, cached)
    #expect(!added)
  }

  @Test func threePrototypesAreCachedAndFourAreNot() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let third = heap.rootedObject()
    let second = heap.rootedObject(prototype: third)
    let first = heap.rootedObject(prototype: second)
    let object = heap.rootedObject(prototype: first)
    let found = heap.cacheableAddition(object, key)
    let cached = try #require(found)
    let other = heap.rootedObject(prototype: first)
    let added = heap.addCachedProperty(.number(1), to: other, cached)
    #expect(added)
    let deeper = heap.rootedObject(prototype: object)
    #expect(heap.cacheableAddition(deeper, key) == nil)
  }

  @Test func aKeyAnywhereOnTheChainIsNotCacheable() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let holder = heap.rootedObject()
    try heap.createDataProperty(holder, key, .number(0))
    let prototype = heap.rootedObject(prototype: holder)
    let object = heap.rootedObject(prototype: prototype)
    #expect(heap.cacheableAddition(object, key) == nil)
    #expect(heap.cacheableAddition(holder, key) == nil)
  }

  @Test func indicesArraysProxiesAndDictionariesAreNotCacheable() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let gone = heap.propertyKey("gone")
    let object = heap.rootedObject()
    #expect(heap.cacheableAddition(object, .index(0)) == nil)
    let array = try heap.rootedArray()
    #expect(heap.cacheableAddition(array, key) == nil)
    let handler = heap.rootedObject()
    let proxy = heap.makeProxy(target: object, handler: handler, call: nil)
    _ = heap.root(.object(proxy))
    let behindProxy = heap.rootedObject(prototype: proxy)
    #expect(heap.cacheableAddition(behindProxy, key) == nil)
    try heap.createDataProperty(object, gone, .number(0))
    _ = heap.delete(object, gone)
    #expect(heap.cacheableAddition(object, key) == nil)
  }

  @Test func aPropertyPastTheInlineSlotsIsAdded() throws {
    var heap = JSHeap()
    let first = heap.rootedObject()
    let second = heap.rootedObject()
    for position in 0..<ObjectRow.inlineSlotCount {
      let name = heap.propertyKey("p\(position)")
      try heap.createDataProperty(first, name, .number(Double(position)))
      try heap.createDataProperty(second, name, .number(Double(position)))
    }
    let key = heap.propertyKey("last")
    let found = heap.cacheableAddition(first, key)
    let cached = try #require(found)
    let added = heap.addCachedProperty(.number(9), to: second, cached)
    #expect(added)
    #expect(heap.value(second, key) == .number(9))
    #expect(heap.value(second, heap.propertyKey("p0")) == .number(0))
  }

  @Test func anObjectAtTheShapeLimitIsNotCacheable() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    for position in 0..<ShapeTree.maximumProperties {
      try heap.createDataProperty(object, heap.propertyKey("p\(position)"), .number(0))
    }
    #expect(heap.cacheableAddition(object, heap.propertyKey("last")) == nil)
  }
}
