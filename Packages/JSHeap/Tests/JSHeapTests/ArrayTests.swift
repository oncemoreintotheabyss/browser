import Testing

@testable import JSHeap

/// Array exotic objects: [[DefineOwnProperty]] (10.4.2.1), ArrayCreate
/// (10.4.2.2), and ArraySetLength (10.4.2.4).
@Suite struct ArrayTests {
  @Test func anArrayStartsWithItsLength() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray(length: 3)
    let lengthKey = heap.propertyKey("length")
    #expect(heap.isArray(array) == true)
    #expect(
      heap.getOwnProperty(array, lengthKey)
        == .data(.number(3), writable: true, enumerable: false, configurable: false))
    #expect(heap.keyNames(array) == ["length"])
  }

  @Test func arrayCreateRefusesALengthPast32Bits() {
    var heap = JSHeap()
    #expect(throws: ObjectOperationError.invalidArrayLength) {
      try heap.makeArray(length: 4_294_967_296, prototype: nil)
    }
  }

  @Test(arguments: policies)
  func definingAnIndexPastTheEndGrowsTheLength(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let array = try heap.rootedArray()
    try heap.createDataProperty(array, .index(4), heap.rootedString("e"))
    heap.collectGarbageIfDue()
    #expect(heap.length(ofArray: array) == 5)
    try heap.createDataProperty(array, .index(1), .number(1))
    #expect(heap.length(ofArray: array) == 5)
    #expect(heap.keyNames(array) == ["1", "4", "length"])
  }

  @Test func aReadOnlyLengthStopsGrowth() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray(length: 2)
    let lengthKey = heap.propertyKey("length")
    #expect(
      try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(writable: false)) == true)
    #expect(try heap.createDataProperty(array, .index(2), .number(0)) == false)
    #expect(try heap.createDataProperty(array, .index(1), .number(0)) == true)
    #expect(heap.length(ofArray: array) == 2)
  }

  @Test(arguments: policies)
  func shrinkingDeletesElementsFromTheEnd(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let array = try heap.rootedArray()
    for index in 0..<6 {
      try heap.createDataProperty(array, .index(UInt32(index)), heap.rootedString("x"))
    }
    let lengthKey = heap.propertyKey("length")
    #expect(try heap.set(array, lengthKey, .number(2)) == .completed(true))
    heap.collectGarbageIfDue()
    #expect(heap.length(ofArray: array) == 2)
    #expect(heap.keyNames(array) == ["0", "1", "length"])
  }

  @Test(arguments: policies)
  func shrinkingKeepsWhatIsBelowTheNewLength(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let array = try heap.rootedArray()
    for index in [0, 1, 4, 5, 7] {
      try heap.createDataProperty(array, .index(UInt32(index)), heap.rootedString("x"))
    }
    try heap.defineOwnProperty(array, .index(2), .data(.number(2), writable: false))
    let lengthKey = heap.propertyKey("length")
    #expect(try heap.set(array, lengthKey, .number(5)) == .completed(true))
    heap.collectGarbageIfDue()
    #expect(heap.length(ofArray: array) == 5)
    #expect(heap.keyNames(array) == ["0", "1", "2", "4", "length"])
    #expect(try heap.set(array, .index(5), .number(5)) == .completed(true))
    #expect(heap.keyNames(array) == ["0", "1", "2", "4", "5", "length"])
    #expect(try heap.set(array, lengthKey, .number(3)) == .completed(true))
    #expect(heap.keyNames(array) == ["0", "1", "2", "length"])
    #expect(try heap.set(array, lengthKey, .number(0)) == .completed(true))
    #expect(heap.keyNames(array) == ["length"])
  }

  @Test func aNonConfigurableElementStopsTheShrink() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray()
    for index in 0..<6 { try heap.createDataProperty(array, .index(UInt32(index)), .number(0)) }
    try heap.defineOwnProperty(array, .index(3), PropertyDescriptor(configurable: false))
    let lengthKey = heap.propertyKey("length")
    #expect(
      try heap.defineOwnProperty(
        array, lengthKey, PropertyDescriptor(value: .number(1), writable: false)) == false)
    #expect(heap.length(ofArray: array) == 4)
    #expect(heap.keyNames(array) == ["0", "1", "2", "3", "length"])
    // The deferred [[Writable]]: false still applies.
    #expect(heap.getOwnProperty(array, lengthKey)?.writable == false)
  }

  @Test func makingLengthReadOnlyWhileShrinking() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray(length: 5)
    let lengthKey = heap.propertyKey("length")
    #expect(
      try heap.defineOwnProperty(
        array, lengthKey, PropertyDescriptor(value: .number(1), writable: false)) == true)
    #expect(
      heap.getOwnProperty(array, lengthKey)
        == .data(.number(1), writable: false, enumerable: false, configurable: false))
    #expect(
      try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(value: .number(0))) == false)
    #expect(
      try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(value: .number(1))) == true)
  }

  @Test(arguments: [1.5, -1, Double.nan, 4_294_967_296, Double.infinity])
  func anInvalidLengthIsARangeError(_ length: Double) throws {
    var heap = JSHeap()
    let array = try heap.rootedArray()
    let lengthKey = heap.propertyKey("length")
    #expect(throws: ObjectOperationError.invalidArrayLength) {
      try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(value: .number(length)))
    }
  }

  @Test func aLengthIsConvertedWithToNumber() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray()
    let lengthKey = heap.propertyKey("length")
    let three = heap.rootedString(" 3 ")
    #expect(try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(value: three)) == true)
    #expect(heap.length(ofArray: array) == 3)
    #expect(try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(value: .true)) == true)
    #expect(heap.length(ofArray: array) == 1)
    #expect(
      try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(value: .number(-0.0))) == true
    )
    #expect(heap.length(ofArray: array) == 0)
  }

  @Test func aSymbolOrObjectLengthIsNotConvertedHere() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray()
    let lengthKey = heap.propertyKey("length")
    let symbol = JSValue.symbol(heap.makeSymbol(description: nil))
    #expect(throws: ObjectOperationError.symbolToNumber) {
      try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(value: symbol))
    }
    #expect(throws: ObjectOperationError.needsPrimitive) {
      try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(value: .object(array)))
    }
  }

  @Test func lengthCannotBecomeAnAccessorOrConfigurable() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray()
    let lengthKey = heap.propertyKey("length")
    #expect(
      try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(getter: .undefined)) == false)
    #expect(
      try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(configurable: true)) == false)
    #expect(
      try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(enumerable: true)) == false)
    #expect(heap.delete(array, lengthKey) == false)
  }

  @Test func sparseAndDenseElementsMix() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray()
    try heap.createDataProperty(array, .index(0), .number(0))
    try heap.createDataProperty(array, .index(3_000_000_000), .number(1))
    try heap.createDataProperty(array, .index(2), .number(2))
    #expect(heap.length(ofArray: array) == 3_000_000_001)
    #expect(heap.keyNames(array) == ["0", "2", "3000000000", "length"])
    #expect(heap.value(array, .index(1)) == .undefined)
    #expect(heap.value(array, .index(3_000_000_000)) == .number(1))
  }
}
