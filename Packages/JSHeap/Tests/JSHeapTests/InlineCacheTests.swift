import Testing

@testable import JSHeap

/// The inline-cache API and its validity rule.
@Suite struct InlineCacheTests {
  @Test func aHitReadsAndWritesTheSlot() throws {
    var heap = JSHeap()
    let keys = (0..<6).map { heap.propertyKey("p\($0)") }
    let first = heap.rootedObject()
    let second = heap.rootedObject()
    for (position, key) in keys.enumerated() {
      try heap.createDataProperty(first, key, .number(Double(position)))
      try heap.createDataProperty(second, key, .number(Double(position * 10)))
    }
    #expect(heap.shapeID(of: first) == heap.shapeID(of: second))
    for (position, key) in keys.enumerated() {
      let found = heap.cacheableProperty(first, key)
      let cached = try #require(found)
      #expect(cached.isWritable)
      #expect(heap.cachedValue(of: second, cached) == .number(Double(position * 10)))
      let written = heap.setCachedValue(.number(-1), of: second, cached)
      #expect(written)
      #expect(heap.value(second, key) == .number(-1))
    }
  }

  @Test func anotherShapeMisses() throws {
    var heap = JSHeap()
    let cachedKey = heap.propertyKey("x")
    let otherKey = heap.propertyKey("y")
    let first = heap.rootedObject()
    let second = heap.rootedObject()
    try heap.createDataProperty(first, cachedKey, .number(1))
    try heap.createDataProperty(second, otherKey, .number(2))
    try heap.createDataProperty(second, cachedKey, .number(3))
    let found = heap.cacheableProperty(first, cachedKey)
    let cached = try #require(found)
    #expect(heap.cachedValue(of: second, cached) == nil)
    let written = heap.setCachedValue(.number(4), of: second, cached)
    #expect(!written)
    #expect(heap.value(second, cachedKey) == .number(3))
  }

  @Test func changingAttributesOrDeletingMisses() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let object = heap.rootedObject()
    try heap.createDataProperty(object, key, .number(1))
    let found = heap.cacheableProperty(object, key)
    let cached = try #require(found)
    try heap.defineOwnProperty(object, key, PropertyDescriptor(writable: false))
    #expect(heap.cachedValue(of: object, cached) == nil)
    #expect(heap.shapeID(of: object) == nil)
    let other = heap.rootedObject()
    try heap.createDataProperty(other, key, .number(1))
    #expect(heap.cachedValue(of: other, cached) == .number(1))
    _ = heap.delete(other, key)
    #expect(heap.cachedValue(of: other, cached) == nil)
  }

  @Test func aDictionaryModeObjectHitsByItsKey() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let object = heap.rootedObject()
    let gone = heap.propertyKey("gone")
    try heap.createDataProperty(object, gone, .number(0))
    try heap.createDataProperty(object, key, .number(1))
    _ = heap.delete(object, gone)
    #expect(heap.shapeID(of: object) == nil)
    let found = heap.cacheableProperty(object, key)
    let cached = try #require(found)
    #expect(cached.isWritable)
    #expect(heap.cachedValue(of: object, cached) == .number(1))
    let written = heap.setCachedValue(.number(2), of: object, cached)
    #expect(written)
    #expect(heap.value(object, key) == .number(2))
  }

  @Test func aDictionaryModeEntryMissesOnceItsPropertyChanges() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let object = heap.rootedObject()
    try heap.createDataProperty(object, key, .number(1))
    try heap.defineOwnProperty(object, key, PropertyDescriptor(enumerable: false))
    let found = heap.cacheableProperty(object, key)
    let cached = try #require(found)
    try heap.defineOwnProperty(object, key, PropertyDescriptor(writable: false))
    #expect(heap.cachedValue(of: object, cached) == .number(1))
    let written = heap.setCachedValue(.number(2), of: object, cached)
    #expect(!written)
    #expect(heap.value(object, key) == .number(1))
    try heap.defineOwnProperty(object, key, PropertyDescriptor(getter: .undefined))
    #expect(heap.cachedValue(of: object, cached) == nil)
    _ = heap.delete(object, key)
    try heap.createDataProperty(object, key, .number(3))
    #expect(heap.cachedValue(of: object, cached) == nil)
  }

  @Test func aDictionaryModeEntryMissesAnotherObjectWithoutTheKey() throws {
    var heap = JSHeap()
    let key = heap.propertyKey("x")
    let other = heap.propertyKey("y")
    let first = heap.rootedObject()
    let second = heap.rootedObject()
    try heap.createDataProperty(first, key, .number(1))
    try heap.createDataProperty(second, other, .number(2))
    try heap.defineOwnProperty(first, key, PropertyDescriptor(enumerable: false))
    try heap.defineOwnProperty(second, other, PropertyDescriptor(enumerable: false))
    let found = heap.cacheableProperty(first, key)
    let cached = try #require(found)
    #expect(heap.cachedValue(of: second, cached) == nil)
    let written = heap.setCachedValue(.number(3), of: second, cached)
    #expect(!written)
  }

  @Test func accessorsIndicesAndMissingKeysAreNotCacheable() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let accessor = heap.propertyKey("accessor")
    let readOnly = heap.propertyKey("readOnly")
    try heap.defineOwnProperty(object, accessor, PropertyDescriptor(getter: .undefined))
    try heap.defineOwnProperty(object, readOnly, .data(.number(1), writable: false))
    try heap.createDataProperty(object, .index(0), .number(1))
    #expect(heap.cacheableProperty(object, accessor) == nil)
    #expect(heap.cacheableProperty(object, .index(0)) == nil)
    #expect(heap.cacheableProperty(object, heap.propertyKey("missing")) == nil)
    #expect(heap.cacheableProperty(object, readOnly)?.isWritable == false)
  }
}
