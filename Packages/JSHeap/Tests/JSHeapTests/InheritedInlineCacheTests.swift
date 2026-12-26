import Testing

@testable import JSHeap

/// Inline caches for a data property found on a prototype: the receiver's
/// shape and kind, each prototype's identity, and the shapes between.
@Suite struct InheritedInlineCacheTests {
  @Test func anotherReceiverWithTheSameShapeAndPrototypeHits() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let prototype = heap.rootedObject()
    try heap.createDataProperty(prototype, key, .number(1))
    let first = heap.rootedObject(prototype: prototype)
    let second = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedProperty(first, key)
    let cached = try #require(found)
    #expect(!cached.isWritable)
    #expect(heap.cachedValue(of: second, cached) == .number(1))
    try heap.createDataProperty(prototype, key, .number(2))
    #expect(heap.cachedValue(of: second, cached) == .number(2))
  }

  @Test func anOwnPropertyIsNotInherited() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let prototype = heap.rootedObject()
    try heap.createDataProperty(prototype, key, .number(1))
    let object = heap.rootedObject(prototype: prototype)
    try heap.createDataProperty(object, key, .number(2))
    #expect(heap.cacheableInheritedProperty(object, key) == nil)
    #expect(heap.cacheableInheritedProperty(prototype, key) == nil)
  }

  @Test func aReceiverThatGainsTheKeyMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let prototype = heap.rootedObject()
    try heap.createDataProperty(prototype, key, .number(1))
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedProperty(object, key)
    let cached = try #require(found)
    try heap.createDataProperty(object, key, .number(2))
    #expect(heap.cachedValue(of: object, cached) == nil)
  }

  @Test func aReceiverWithAnotherPrototypeMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let prototype = heap.rootedObject()
    let other = heap.rootedObject()
    try heap.createDataProperty(prototype, key, .number(1))
    try heap.createDataProperty(other, key, .number(2))
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedProperty(object, key)
    let cached = try #require(found)
    _ = heap.setPrototypeOf(object, to: other)
    #expect(heap.cachedValue(of: object, cached) == nil)
  }

  @Test func aPrototypeThatLosesTheKeyMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let prototype = heap.rootedObject()
    try heap.createDataProperty(prototype, key, .number(1))
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedProperty(object, key)
    let cached = try #require(found)
    _ = heap.delete(prototype, key)
    #expect(heap.cachedValue(of: object, cached) == nil)
  }

  @Test func aPrototypeInDictionaryModeHitsByItsKey() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let prototype = heap.rootedObject()
    try heap.createDataProperty(prototype, key, .number(1))
    try heap.defineOwnProperty(prototype, key, PropertyDescriptor(enumerable: false))
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedProperty(object, key)
    let cached = try #require(found)
    #expect(heap.cachedValue(of: object, cached) == .number(1))
    try heap.defineOwnProperty(prototype, key, PropertyDescriptor(getter: .undefined))
    #expect(heap.cachedValue(of: object, cached) == nil)
  }

  @Test func aPropertyTwoPrototypesUpHits() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let holder = heap.rootedObject()
    try heap.createDataProperty(holder, key, .number(1))
    let between = heap.rootedObject(prototype: holder)
    let object = heap.rootedObject(prototype: between)
    let found = heap.cacheableInheritedProperty(object, key)
    let cached = try #require(found)
    #expect(heap.cachedValue(of: object, cached) == .number(1))
    try heap.createDataProperty(between, key, .number(2))
    #expect(heap.cachedValue(of: object, cached) == nil)
  }

  @Test func aPrototypeBetweenThatChangesItsPrototypeMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let holder = heap.rootedObject()
    let other = heap.rootedObject()
    try heap.createDataProperty(holder, key, .number(1))
    try heap.createDataProperty(other, key, .number(2))
    let between = heap.rootedObject(prototype: holder)
    let object = heap.rootedObject(prototype: between)
    let found = heap.cacheableInheritedProperty(object, key)
    let cached = try #require(found)
    _ = heap.setPrototypeOf(between, to: other)
    #expect(heap.cachedValue(of: object, cached) == nil)
  }

  @Test func aPropertyThreePrototypesUpIsNotCacheable() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let holder = heap.rootedObject()
    try heap.createDataProperty(holder, key, .number(1))
    let farther = heap.rootedObject(prototype: holder)
    let nearer = heap.rootedObject(prototype: farther)
    let object = heap.rootedObject(prototype: nearer)
    #expect(heap.cacheableInheritedProperty(object, key) == nil)
  }

  @Test func accessorsMissingKeysAndIndicesAreNotCacheable() throws {
    var heap = JSHeap()
    let accessor = heap.propertyKey("accessor")
    let prototype = heap.rootedObject()
    try heap.defineOwnProperty(prototype, accessor, PropertyDescriptor(getter: .undefined))
    try heap.createDataProperty(prototype, .index(0), .number(1))
    let object = heap.rootedObject(prototype: prototype)
    #expect(heap.cacheableInheritedProperty(object, accessor) == nil)
    #expect(heap.cacheableInheritedProperty(object, .index(0)) == nil)
    #expect(heap.cacheableInheritedProperty(object, heap.propertyKey("missing")) == nil)
  }

  @Test func anAccessorBetweenHidesTheHolder() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let holder = heap.rootedObject()
    try heap.createDataProperty(holder, key, .number(1))
    let between = heap.rootedObject(prototype: holder)
    try heap.defineOwnProperty(between, key, PropertyDescriptor(getter: .undefined))
    let object = heap.rootedObject(prototype: between)
    #expect(heap.cacheableInheritedProperty(object, key) == nil)
  }

  @Test func aReceiverInDictionaryModeIsNotCacheable() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let gone = heap.propertyKey("gone")
    let prototype = heap.rootedObject()
    try heap.createDataProperty(prototype, key, .number(1))
    let object = heap.rootedObject(prototype: prototype)
    try heap.createDataProperty(object, gone, .number(0))
    _ = heap.delete(object, gone)
    #expect(heap.cacheableInheritedProperty(object, key) == nil)
  }

  @Test func aReceiverOfAnotherKindMisses() throws {
    var heap = JSHeap()
    let length = heap.propertyKey("length")
    let prototype = heap.rootedObject()
    try heap.createDataProperty(prototype, length, .number(7))
    let object = heap.rootedObject(prototype: prototype)
    let array = try heap.rootedArray()
    _ = heap.setPrototypeOf(array, to: prototype)
    let found = heap.cacheableInheritedProperty(object, length)
    let cached = try #require(found)
    #expect(heap.cachedValue(of: array, cached) == nil)
    #expect(heap.cacheableInheritedProperty(array, length) == nil)
  }

  @Test func aTypedArraysNumericKeyIsNotCacheable() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("1.5")
    let prototype = heap.rootedObject()
    try heap.createDataProperty(prototype, key, .number(1))
    let data = ArrayBufferData(byteLength: 4, maxByteLength: nil)
    let buffer = heap.makeArrayBuffer(data, prototype: prototype)
    _ = heap.root(.object(buffer))
    let view = TypedArrayView(buffer: buffer, elementType: .uint8, byteOffset: 0, length: 4)
    let typedArray = heap.makeTypedArray(view, prototype: prototype)
    _ = heap.root(.object(typedArray))
    #expect(heap.cacheableInheritedProperty(typedArray, key) == nil)
    #expect(heap.cacheableInheritedProperty(buffer, key) != nil)
  }

  @Test func aProxyOnTheChainIsNotCacheable() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let target = heap.rootedObject()
    try heap.createDataProperty(target, key, .number(1))
    let handler = heap.rootedObject()
    let proxy = heap.makeProxy(target: target, handler: handler, call: nil)
    _ = heap.root(.object(proxy))
    let object = heap.rootedObject(prototype: proxy)
    #expect(heap.cacheableInheritedProperty(object, key) == nil)
    #expect(heap.cacheableInheritedProperty(proxy, key) == nil)
  }

  @Test func anInheritedEntryIsNeverWritten() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("method")
    let prototype = heap.rootedObject()
    try heap.createDataProperty(prototype, key, .number(1))
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedProperty(object, key)
    let cached = try #require(found)
    #expect(heap.cacheableProperty(object, key) == nil)
    #expect(!cached.isWritable)
  }
}
