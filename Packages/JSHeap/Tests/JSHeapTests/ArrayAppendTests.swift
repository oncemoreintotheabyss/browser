import Testing

@testable import JSHeap

/// [[Set]] of the index equal to an array's length, which appends an
/// element: the fast path, and the cases that must still take the
/// ordinary one.
@Suite struct ArrayAppendTests {
  @Test(arguments: policies)
  func appendingGrowsTheLength(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let prototype = try heap.rootedArray()
    let array = try heap.makeArray(prototype: prototype)
    _ = heap.root(.object(array))
    for index in 0..<3 {
      #expect(
        try heap.set(array, .index(UInt32(index)), heap.rootedString("x")) == .completed(true))
      heap.collectGarbageIfDue()
    }
    #expect(heap.length(ofArray: array) == 3)
    #expect(heap.keyNames(array) == ["0", "1", "2", "length"])
    #expect(
      heap.getOwnProperty(array, .index(2))?.enumerable == true
        && heap.getOwnProperty(array, .index(2))?.configurable == true)
  }

  @Test func aSetterOnThePrototypeIsCalled() throws {
    var heap = JSHeap()
    let prototype = try heap.rootedArray()
    let array = try heap.makeArray(prototype: prototype)
    _ = heap.root(.object(array))
    let setter = JSValue.object(heap.rootedObject())
    try heap.defineOwnProperty(prototype, .index(0), PropertyDescriptor(setter: setter))
    #expect(
      try heap.set(array, .index(0), .number(1)) == .callSetter(setter, receiver: .object(array)))
    #expect(heap.length(ofArray: array) == 0)
  }

  @Test func aReadOnlyIndexOnThePrototypeRefuses() throws {
    var heap = JSHeap()
    let grandparent = heap.rootedObject()
    let prototype = heap.rootedObject(prototype: grandparent)
    let array = try heap.makeArray(prototype: prototype)
    _ = heap.root(.object(array))
    try heap.defineOwnProperty(grandparent, .index(0), .data(.number(0), writable: false))
    #expect(try heap.set(array, .index(0), .number(1)) == .completed(false))
    #expect(heap.length(ofArray: array) == 0)
  }

  @Test func aNonExtensibleArrayRefuses() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray()
    heap.preventExtensions(array)
    #expect(try heap.set(array, .index(0), .number(1)) == .completed(false))
    #expect(heap.length(ofArray: array) == 0)
  }

  @Test func aReadOnlyLengthRefuses() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray()
    let lengthKey = heap.propertyKey("length")
    try heap.defineOwnProperty(array, lengthKey, PropertyDescriptor(writable: false))
    #expect(try heap.set(array, .index(0), .number(1)) == .completed(false))
    #expect(heap.length(ofArray: array) == 0)
  }

  @Test func aProxyOnThePrototypeChainIsAsked() throws {
    var heap = JSHeap()
    let target = heap.rootedObject()
    let handler = heap.rootedObject()
    let proxy = heap.makeProxy(target: target, handler: handler, call: nil)
    _ = heap.root(.object(proxy))
    let array = try heap.makeArray(prototype: proxy)
    _ = heap.root(.object(array))
    #expect(try heap.set(array, .index(0), .number(1)) == .proxy(proxy))
  }

  @Test func anotherReceiverGetsTheProperty() throws {
    var heap = JSHeap()
    let array = try heap.rootedArray()
    let receiver = heap.rootedObject()
    #expect(
      try heap.set(array, .index(0), .number(1), receiver: .object(receiver)) == .completed(true))
    #expect(heap.length(ofArray: array) == 0)
    #expect(heap.getOwnProperty(receiver, .index(0))?.value == .number(1))
  }
}
