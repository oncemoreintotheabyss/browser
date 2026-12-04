import Testing

@testable import JSHeap

/// OrdinaryGetOwnProperty (10.1.5.1), OrdinaryDefineOwnProperty (10.1.6.1),
/// and ValidateAndApplyPropertyDescriptor (10.1.6.3), step by step.
@Suite struct DefineOwnPropertyTests {
  @Test(arguments: policies)
  func absentFieldsDefaultToFalseAndUndefined(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(enumerable: true)) == true)
    heap.collectGarbageIfDue()
    #expect(
      heap.getOwnProperty(object, key)
        == .data(.undefined, writable: false, enumerable: true, configurable: false))
  }

  @Test func anAccessorIsCreatedWithDefaults() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let getter = JSValue.object(heap.rootedObject())
    let key = heap.propertyKey("x")
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(getter: getter)) == true)
    #expect(
      heap.getOwnProperty(object, key)
        == PropertyDescriptor(
          getter: getter, setter: .undefined, enumerable: false, configurable: false))
  }

  @Test func aNonExtensibleObjectRefusesNewProperties() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    heap.preventExtensions(object)
    let key = heap.propertyKey("x")
    #expect(try heap.defineOwnProperty(object, key, .data(.number(1))) == false)
    #expect(heap.getOwnProperty(object, key) == nil)
    #expect(try heap.defineOwnProperty(object, .index(0), .data(.number(1))) == false)
  }

  @Test func anEmptyDescriptorChangesNothing() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    try heap.defineOwnProperty(object, key, .data(.number(1), writable: false, configurable: false))
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor()) == true)
    #expect(heap.getOwnProperty(object, key)?.value == .number(1))
  }

  @Test func aNonConfigurablePropertyRefusesChanges() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    try heap.defineOwnProperty(
      object, key, .data(.number(1), writable: true, enumerable: true, configurable: false))
    let getter = JSValue.object(heap.rootedObject())
    #expect(
      try heap.defineOwnProperty(object, key, PropertyDescriptor(configurable: true)) == false)
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(enumerable: false)) == false)
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(getter: getter)) == false)
    // Still writable, so the value and then writability may change.
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(value: .number(2))) == true)
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(writable: false)) == true)
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(writable: true)) == false)
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(value: .number(3))) == false)
    #expect(heap.getOwnProperty(object, key)?.value == .number(2))
  }

  @Test func aFrozenValueAcceptsOnlyTheSameValue() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let nan = heap.propertyKey("nan")
    let zero = heap.propertyKey("zero")
    let text = heap.propertyKey("text")
    try heap.defineOwnProperty(
      object, nan, .data(.number(.nan), writable: false, configurable: false))
    try heap.defineOwnProperty(
      object, zero, .data(.number(0), writable: false, configurable: false))
    try heap.defineOwnProperty(
      object, text, .data(heap.rootedString("a"), writable: false, configurable: false))
    #expect(
      try heap.defineOwnProperty(object, nan, PropertyDescriptor(value: .number(.nan))) == true)
    #expect(
      try heap.defineOwnProperty(object, zero, PropertyDescriptor(value: .number(-0.0))) == false)
    let sameText = heap.rootedString("a")
    #expect(try heap.defineOwnProperty(object, text, PropertyDescriptor(value: sameText)) == true)
  }

  @Test func aNonConfigurableAccessorAcceptsOnlyTheSameFunctions() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    let getter = JSValue.object(heap.rootedObject())
    let other = JSValue.object(heap.rootedObject())
    try heap.defineOwnProperty(object, key, PropertyDescriptor(getter: getter, configurable: false))
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(getter: getter)) == true)
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(getter: other)) == false)
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(setter: .undefined)) == true)
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(setter: other)) == false)
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(value: .number(1))) == false)
  }

  @Test(arguments: policies)
  func dataBecomesAccessorKeepingFlags(_ policy: CollectionPolicy) throws {
    var heap = JSHeap(policy: policy)
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    try heap.defineOwnProperty(
      object, key, .data(.number(1), writable: true, enumerable: false, configurable: true))
    let setter = JSValue.object(heap.makeObject(prototype: nil))
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(setter: setter)) == true)
    heap.collectGarbageIfDue()
    #expect(
      heap.getOwnProperty(object, key)
        == PropertyDescriptor(
          getter: .undefined, setter: setter, enumerable: false, configurable: true))
  }

  @Test func accessorBecomesDataWithDefaults() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    let getter = JSValue.object(heap.rootedObject())
    try heap.defineOwnProperty(
      object, key, PropertyDescriptor(getter: getter, enumerable: true, configurable: true))
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(value: .number(5))) == true)
    #expect(
      heap.getOwnProperty(object, key)
        == .data(.number(5), writable: false, enumerable: true, configurable: true))
  }

  @Test func presentFieldsOverwriteAndAbsentOnesStay() throws {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    try heap.defineOwnProperty(object, key, .data(.number(1)))
    #expect(try heap.defineOwnProperty(object, key, PropertyDescriptor(enumerable: false)) == true)
    #expect(
      heap.getOwnProperty(object, key)
        == .data(.number(1), writable: true, enumerable: false, configurable: true))
  }

  @Test func compatibilityIsValidationWithoutAnObject() {
    let heap = JSHeap()
    let current = OwnProperty(attributes: [.enumerable], value: .number(1))
    #expect(
      heap.validateAndApplyPropertyDescriptor(extensible: false, .data(.number(1)), current: nil)
        == .rejected)
    #expect(
      heap.validateAndApplyPropertyDescriptor(
        extensible: true, PropertyDescriptor(value: .number(1)), current: current)
        == .accepted)
  }
}
