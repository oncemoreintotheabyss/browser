import Testing

@testable import JSHeap

/// Inline caches for an accessor found on a prototype, as Web IDL puts every
/// DOM attribute: a hit hands back the getter for the interpreter to call.
@Suite struct InheritedAccessorCacheTests {
  @Test func anotherReceiverWithTheSameShapeAndPrototypeGetsTheGetter() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("size")
    let getter = heap.rootedObject()
    let replacement = heap.rootedObject()
    let prototype = heap.rootedObject()
    try heap.defineOwnProperty(
      prototype, key, PropertyDescriptor(getter: .object(getter), configurable: true))
    let first = heap.rootedObject(prototype: prototype)
    let second = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedAccessor(first, key)
    let cached = try #require(found)
    #expect(cached.isAccessor)
    #expect(!cached.isWritable)
    #expect(heap.cachedGetter(of: second, cached) == .object(getter))
    try heap.defineOwnProperty(prototype, key, PropertyDescriptor(getter: .object(replacement)))
    #expect(heap.cachedGetter(of: second, cached) == .object(replacement))
  }

  @Test func anAccessorWithoutAGetterGivesUndefined() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("onlySet")
    let setter = heap.rootedObject()
    let prototype = heap.rootedObject()
    try heap.defineOwnProperty(prototype, key, PropertyDescriptor(setter: .object(setter)))
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedAccessor(object, key)
    let cached = try #require(found)
    #expect(heap.cachedGetter(of: object, cached) == .undefined)
  }

  @Test func anAccessorTwoPrototypesUpIsCached() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("size")
    let getter = heap.rootedObject()
    let holder = heap.rootedObject()
    try heap.defineOwnProperty(holder, key, PropertyDescriptor(getter: .object(getter)))
    let between = heap.rootedObject(prototype: holder)
    let object = heap.rootedObject(prototype: between)
    let found = heap.cacheableInheritedAccessor(object, key)
    let cached = try #require(found)
    #expect(heap.cachedGetter(of: object, cached) == .object(getter))
    _ = heap.setPrototypeOf(between, to: nil)
    #expect(heap.cachedGetter(of: object, cached) == nil)
  }

  @Test func aReceiverThatGainsTheKeyMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("size")
    let getter = heap.rootedObject()
    let prototype = heap.rootedObject()
    try heap.defineOwnProperty(prototype, key, PropertyDescriptor(getter: .object(getter)))
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedAccessor(object, key)
    let cached = try #require(found)
    try heap.createDataProperty(object, key, .number(1))
    #expect(heap.cachedGetter(of: object, cached) == nil)
  }

  @Test func anAccessorThatBecomesADataPropertyMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("size")
    let getter = heap.rootedObject()
    let prototype = heap.rootedObject()
    try heap.defineOwnProperty(
      prototype, key, PropertyDescriptor(getter: .object(getter), configurable: true))
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedAccessor(object, key)
    let cached = try #require(found)
    try heap.defineOwnProperty(prototype, key, .data(.number(1)))
    #expect(heap.cachedGetter(of: object, cached) == nil)
  }

  @Test func aHolderInDictionaryModeIsCachedByPosition() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("size")
    let gone = heap.propertyKey("gone")
    let getter = heap.rootedObject()
    let prototype = heap.rootedObject()
    try heap.createDataProperty(prototype, gone, .number(0))
    _ = heap.delete(prototype, gone)
    try heap.defineOwnProperty(
      prototype, key, PropertyDescriptor(getter: .object(getter), configurable: true))
    let object = heap.rootedObject(prototype: prototype)
    let found = heap.cacheableInheritedAccessor(object, key)
    let cached = try #require(found)
    #expect(heap.cachedGetter(of: object, cached) == .object(getter))
    try heap.defineOwnProperty(prototype, key, .data(.number(1)))
    #expect(heap.cachedGetter(of: object, cached) == nil)
  }

  @Test func anAccessorEntryIsNoValueAndADataEntryIsNoGetter() throws {
    var heap = JSHeap()
    let accessor = heap.propertyKey("size")
    let data = heap.propertyKey("method")
    let getter = heap.rootedObject()
    let prototype = heap.rootedObject()
    try heap.defineOwnProperty(prototype, accessor, PropertyDescriptor(getter: .object(getter)))
    try heap.createDataProperty(prototype, data, .number(1))
    let object = heap.rootedObject(prototype: prototype)
    let foundAccessor = heap.cacheableInheritedAccessor(object, accessor)
    let foundData = heap.cacheableInheritedProperty(object, data)
    let cachedAccessor = try #require(foundAccessor)
    let cachedData = try #require(foundData)
    #expect(heap.cachedValue(of: object, cachedAccessor) == nil)
    #expect(heap.cachedGetter(of: object, cachedData) == nil)
    #expect(!cachedData.isAccessor)
  }

  @Test func dataPropertiesOwnAccessorsAndMissingKeysAreNotCacheable() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("size")
    let data = heap.propertyKey("method")
    let getter = heap.rootedObject()
    let prototype = heap.rootedObject()
    try heap.defineOwnProperty(prototype, key, PropertyDescriptor(getter: .object(getter)))
    try heap.createDataProperty(prototype, data, .number(1))
    let object = heap.rootedObject(prototype: prototype)
    #expect(heap.cacheableInheritedAccessor(object, data) == nil)
    #expect(heap.cacheableInheritedAccessor(prototype, key) == nil)
    #expect(heap.cacheableInheritedAccessor(object, heap.propertyKey("missing")) == nil)
  }
}
