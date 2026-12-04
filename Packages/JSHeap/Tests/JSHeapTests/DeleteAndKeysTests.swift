import Testing

@testable import JSHeap

/// OrdinaryDelete (10.1.10.1) and OrdinaryOwnPropertyKeys (10.1.11.1).
@Suite struct DeleteAndKeysTests {
  @Test(arguments: policies)
  func deleteRemovesConfigurableProperties(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    let fixed = heap.propertyKey("fixed")
    try heap.createDataProperty(object, key, heap.rootedString("value"))
    try heap.defineOwnProperty(object, fixed, .data(.number(1), configurable: false))
    #expect(heap.delete(object, key) == true)
    heap.collectGarbageIfDue()
    #expect(heap.getOwnProperty(object, key) == nil)
    #expect(heap.delete(object, fixed) == false)
    #expect(heap.getOwnProperty(object, fixed)?.value == .number(1))
    #expect(heap.delete(object, heap.propertyKey("missing")) == true)
  }

  @Test func deleteRemovesElements() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    try heap.createDataProperty(object, .index(3), .number(3))
    #expect(heap.delete(object, .index(3)) == true)
    #expect(heap.getOwnProperty(object, .index(3)) == nil)
  }

  @Test(arguments: policies)
  func keysComeInSpecOrder(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let object = heap.rootedObject()
    let firstSymbol = heap.makeSymbol(description: nil)
    let secondSymbol = heap.makeSymbol(description: nil)
    try heap.createDataProperty(object, .symbol(firstSymbol), .number(0))
    try heap.createDataProperty(object, heap.propertyKey("b"), .number(0))
    try heap.createDataProperty(object, .index(10), .number(0))
    try heap.createDataProperty(object, heap.propertyKey("a"), .number(0))
    try heap.createDataProperty(object, .index(2), .number(0))
    try heap.createDataProperty(object, .symbol(secondSymbol), .number(0))
    try heap.createDataProperty(object, heap.propertyKey("4294967295"), .number(0))
    try heap.defineOwnProperty(object, .index(4_000_000), .data(.number(0), writable: false))
    heap.collectGarbageIfDue()
    #expect(
      heap.keyNames(object) == ["2", "10", "4000000", "b", "a", "4294967295", "symbol", "symbol"])
    let symbols = heap.ownPropertyKeys(object).compactMap(\.symbol)
    #expect(symbols == [firstSymbol, secondSymbol])
  }

  @Test func aDeletedKeyAddedAgainGoesLast() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    for name in ["a", "b", "c"] {
      try heap.createDataProperty(object, heap.propertyKey(name), .number(0))
    }
    heap.delete(object, heap.propertyKey("a"))
    try heap.createDataProperty(object, heap.propertyKey("a"), .number(0))
    #expect(heap.keyNames(object) == ["b", "c", "a"])
  }

  @Test func redefiningAKeepsItsPlace() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    for name in ["a", "b", "c"] {
      try heap.createDataProperty(object, heap.propertyKey(name), .number(0))
    }
    try heap.defineOwnProperty(object, heap.propertyKey("a"), PropertyDescriptor(enumerable: false))
    #expect(heap.keyNames(object) == ["a", "b", "c"])
  }
}
