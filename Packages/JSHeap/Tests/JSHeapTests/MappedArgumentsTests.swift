import Testing

@testable import JSHeap

/// Arguments exotic objects (10.4.4): a mapped index reads and writes the
/// parameter's environment slot until it is deleted, redefined as an
/// accessor, or made non-writable.
@Suite struct MappedArgumentsTests {
  /// An arguments object with `values` as its indices, each of the first
  /// `mapped` mapped to the environment slot of the same number.
  private func makeArguments(
    _ heap: inout JSHeap,
    _ values: [Double],
    mapped: Int
  ) throws -> (arguments: JSObject, environment: JSObject) {
    let environment = heap.makeEnvironment(parent: nil, slotCount: values.count)
    let arguments = heap.makeMappedArguments(prototype: nil)
    _ = heap.root(.object(arguments))
    for (index, value) in values.enumerated() {
      heap.setEnvironmentSlot(index, of: environment, to: .number(value))
      try heap.createDataProperty(arguments, .index(UInt32(index)), .number(value))
    }
    for index in 0..<mapped {
      heap.mapArgument(arguments, index: UInt32(index), toSlot: index, of: environment)
    }
    return (arguments, environment)
  }

  @Test(arguments: policies)
  func mappedIndicesReadAndWriteTheEnvironment(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let (arguments, environment) = try makeArguments(&heap, [1, 2], mapped: 1)
    heap.collectGarbageIfDue()
    heap.setEnvironmentSlot(0, of: environment, to: .number(10))
    heap.setEnvironmentSlot(1, of: environment, to: .number(20))
    #expect(heap.value(arguments, .index(0)) == .number(10))
    #expect(heap.getOwnProperty(arguments, .index(0))?.value == .number(10))
    #expect(heap.value(arguments, .index(1)) == .number(2))
    try heap.set(arguments, .index(0), .number(30))
    try heap.set(arguments, .index(1), .number(40))
    #expect(heap.environmentSlot(0, of: environment) == .number(30))
    #expect(heap.environmentSlot(1, of: environment) == .number(20))
  }

  @Test func definingAValueWritesTheEnvironment() throws {
    var heap = JSHeap()
    let (arguments, environment) = try makeArguments(&heap, [1], mapped: 1)
    try heap.defineOwnProperty(arguments, .index(0), PropertyDescriptor(value: .number(5)))
    #expect(heap.environmentSlot(0, of: environment) == .number(5))
    heap.setEnvironmentSlot(0, of: environment, to: .number(6))
    #expect(heap.value(arguments, .index(0)) == .number(6))
  }

  @Test func makingAnIndexNonWritableKeepsTheCurrentValueAndUnmapsIt() throws {
    var heap = JSHeap()
    let (arguments, environment) = try makeArguments(&heap, [1], mapped: 1)
    heap.setEnvironmentSlot(0, of: environment, to: .number(2))
    try heap.defineOwnProperty(arguments, .index(0), PropertyDescriptor(writable: false))
    heap.setEnvironmentSlot(0, of: environment, to: .number(3))
    let descriptor = heap.getOwnProperty(arguments, .index(0))
    #expect(descriptor?.value == .number(2))
    #expect(descriptor?.writable == false)
  }

  @Test func anAccessorUnmapsTheIndex() throws {
    var heap = JSHeap()
    let (arguments, environment) = try makeArguments(&heap, [1], mapped: 1)
    let getter = heap.rootedObject()
    try heap.defineOwnProperty(
      arguments, .index(0),
      PropertyDescriptor(getter: .object(getter), setter: .undefined))
    try heap.defineOwnProperty(arguments, .index(0), .data(.number(4)))
    #expect(heap.environmentSlot(0, of: environment) == .number(1))
  }

  @Test func deletingUnmapsTheIndex() throws {
    var heap = JSHeap()
    let (arguments, environment) = try makeArguments(&heap, [1], mapped: 1)
    let deleted = heap.delete(arguments, .index(0))
    #expect(deleted)
    #expect(heap.getOwnProperty(arguments, .index(0)) == nil)
    try heap.createDataProperty(arguments, .index(0), .number(7))
    #expect(heap.environmentSlot(0, of: environment) == .number(1))
    heap.setEnvironmentSlot(0, of: environment, to: .number(8))
    #expect(heap.value(arguments, .index(0)) == .number(7))
  }

  @Test func anotherReceiverReadsTheEnvironmentButDoesNotWriteIt() throws {
    var heap = JSHeap()
    let (arguments, environment) = try makeArguments(&heap, [1], mapped: 1)
    let child = heap.rootedObject(prototype: arguments)
    heap.setEnvironmentSlot(0, of: environment, to: .number(2))
    #expect(heap.value(child, .index(0)) == .number(2))
    try heap.set(child, .index(0), .number(3))
    #expect(heap.environmentSlot(0, of: environment) == .number(2))
    #expect(heap.getOwnProperty(child, .index(0))?.value == .number(3))
  }

  @Test func anIndexWithoutAPropertyIsNotMapped() throws {
    var heap = JSHeap()
    let (arguments, environment) = try makeArguments(&heap, [1], mapped: 0)
    heap.mapArgument(arguments, index: 1, toSlot: 0, of: environment)
    try heap.createDataProperty(arguments, .index(1), .number(5))
    #expect(heap.environmentSlot(0, of: environment) == .number(1))
  }
}
