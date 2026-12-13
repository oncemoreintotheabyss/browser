import Testing

@testable import JSHeap

/// TypedArray exotic objects (ECMA-262 section 10.4.5) over ArrayBuffer
/// data blocks (25.1).
@Suite struct TypedArrayTests {
  /// A rooted Uint8Array (or `type`) of `length` elements over a fresh
  /// buffer, and the buffer.
  func makeTypedArray(
    _ heap: inout JSHeap,
    _ type: TypedArrayElementType = .uint8,
    length: Int = 4,
    maxByteLength: Int? = nil,
    tracking: Bool = false
  ) -> (typedArray: JSObject, buffer: JSObject) {
    let prototype = heap.rootedObject()
    let data = ArrayBufferData(byteLength: length * type.size, maxByteLength: maxByteLength)
    let buffer = heap.makeArrayBuffer(data, prototype: prototype)
    _ = heap.root(.object(buffer))
    let view = TypedArrayView(
      buffer: buffer, elementType: type, byteOffset: 0, length: tracking ? nil : length)
    let typedArray = heap.makeTypedArray(view, prototype: prototype)
    _ = heap.root(.object(typedArray))
    return (typedArray, buffer)
  }

  @Test func elementsReadAndWriteTheBufferInLittleEndianOrder() throws {
    var heap = JSHeap()
    let (typedArray, buffer) = makeTypedArray(&heap, .uint16, length: 2)
    try heap.set(typedArray, .index(1), .number(0x0102))
    let bytes = heap.arrayBufferData(of: buffer)?.bytes
    #expect(bytes == [0, 0, 2, 1])
    let element = heap.value(typedArray, .index(1))
    #expect(element == .number(0x0102))
  }

  /// A Number written as an element type, and what reading it back gives.
  struct Conversion {
    let type: TypedArrayElementType
    let written: Double
    let read: Double
  }

  @Test func eachTypeConvertsAsItsConversionSays() {
    let conversions = [
      Conversion(type: .float16, written: 1.0009765625, read: 1.0009765625),
      Conversion(type: .float16, written: 65520, read: .infinity),
      Conversion(type: .float32, written: 1.1, read: Double(Float(1.1))),
      Conversion(type: .float64, written: 1.1, read: 1.1),
      Conversion(type: .int8, written: 200, read: -56),
      Conversion(type: .int16, written: 40000, read: -25536),
      Conversion(type: .int32, written: 3e9, read: -1_294_967_296),
      Conversion(type: .uint8, written: -1, read: 255),
      Conversion(type: .uint8Clamped, written: 300, read: 255),
      Conversion(type: .uint8Clamped, written: 2.5, read: 2),
      Conversion(type: .uint16, written: -1, read: 65535),
      Conversion(type: .uint32, written: -1, read: 4_294_967_295),
    ]
    for conversion in conversions {
      var bytes = [UInt8](repeating: 0, count: 8)
      conversion.type.store(conversion.written, into: &bytes, at: 0)
      let read = conversion.type.load(from: bytes, at: 0)
      #expect(read == conversion.read, "\(conversion.type)")
    }
  }

  @Test func bigEndianReversesTheBytes() {
    var bytes = [UInt8](repeating: 0, count: 4)
    TypedArrayElementType.uint32.store(0x0102_0304, into: &bytes, at: 0, littleEndian: false)
    #expect(bytes == [1, 2, 3, 4])
    let read = TypedArrayElementType.uint32.load(from: bytes, at: 0, littleEndian: false)
    #expect(read == 0x0102_0304)
  }

  @Test func numericKeysThatAreNotElementsAreAbsentAndNeverInherited() {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap)
    let prototype = heap.getPrototypeOf(typedArray)!
    for name in ["-0", "1.5", "Infinity", "NaN", "-1", "4"] {
      let key = heap.propertyKey(name)
      _ = try? heap.createDataProperty(prototype, key, .number(7))
      let value = heap.value(typedArray, key)
      let has = heap.hasProperty(typedArray, key)
      let own = heap.getOwnProperty(typedArray, key)
      #expect(value == .undefined, "\(name)")
      #expect(has == .completed(false), "\(name)")
      #expect(own == nil, "\(name)")
    }
  }

  @Test func aKeyThatIsNotCanonicalIsAnOrdinaryProperty() throws {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap)
    let key = heap.propertyKey("01")
    try heap.set(typedArray, key, .number(3))
    let value = heap.value(typedArray, key)
    #expect(value == .number(3))
  }

  @Test func anElementIsAWritableEnumerableConfigurableDataProperty() {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap)
    let own = heap.getOwnProperty(typedArray, .index(0))
    #expect(own == .data(.number(0)))
  }

  @Test func defineOwnPropertyAcceptsOnlyPlainElements() throws {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap)
    let defined = try heap.defineOwnProperty(typedArray, .index(0), .data(.number(5)))
    let value = heap.value(typedArray, .index(0))
    let readOnly = try heap.defineOwnProperty(
      typedArray, .index(0), .data(.number(1), writable: false))
    let missing = try heap.defineOwnProperty(typedArray, .index(9), .data(.number(1)))
    let accessor = try heap.defineOwnProperty(
      typedArray, .index(0), PropertyDescriptor(getter: .undefined))
    #expect(defined)
    #expect(value == .number(5))
    #expect(!readOnly)
    #expect(!missing)
    #expect(!accessor)
  }

  @Test func anObjectValueNeedsTheInterpretersToNumber() {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap)
    let object = JSValue.object(heap.rootedObject())
    var errors: [ObjectOperationError] = []
    do { try heap.set(typedArray, .index(0), object) } catch { errors.append(error) }
    do { try heap.defineOwnProperty(typedArray, .index(0), .data(object)) } catch {
      errors.append(error)
    }
    #expect(errors == [.needsNumber, .needsNumber])
  }

  @Test func elementsCannotBeDeletedButMissingOnesAreGone() {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap)
    let present = heap.delete(typedArray, .index(0))
    let missing = heap.delete(typedArray, .index(4))
    #expect(!present)
    #expect(missing)
  }

  @Test func ownKeysListTheElementsFirst() throws {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap, length: 2)
    try heap.set(typedArray, heap.propertyKey("name"), .number(1))
    let names = heap.keyNames(typedArray)
    #expect(names == ["0", "1", "name"])
  }

  @Test func aDetachedBufferLeavesNoElements() throws {
    var heap = JSHeap()
    let (typedArray, buffer) = makeTypedArray(&heap)
    heap.withArrayBufferData(of: buffer) { data in data.bytes = nil }
    let length = heap.typedArrayLength(of: typedArray)
    let value = heap.value(typedArray, .index(0))
    let result = try heap.set(typedArray, .index(0), .number(1))
    let names = heap.keyNames(typedArray)
    #expect(length == nil)
    #expect(value == .undefined)
    #expect(result == .completed(true))
    #expect(names.isEmpty)
  }

  @Test func aLengthTrackingViewFollowsItsBuffer() {
    var heap = JSHeap()
    let (typedArray, buffer) = makeTypedArray(&heap, length: 4, maxByteLength: 8, tracking: true)
    heap.withArrayBufferData(of: buffer) { data in data.bytes?.append(contentsOf: [9, 9]) }
    let length = heap.typedArrayLength(of: typedArray)
    let value = heap.value(typedArray, .index(5))
    #expect(length == 6)
    #expect(value == .number(9))
  }

  @Test func aFixedViewOfAShrunkBufferIsOutOfBounds() {
    var heap = JSHeap()
    let (typedArray, buffer) = makeTypedArray(&heap, length: 4, maxByteLength: 8)
    heap.withArrayBufferData(of: buffer) { data in data.bytes?.removeLast() }
    let length = heap.typedArrayLength(of: typedArray)
    #expect(length == nil)
  }

  @Test func onlyAFixedLengthViewCanBePreventedFromExtending() {
    var heap = JSHeap()
    let (fixed, _) = makeTypedArray(&heap)
    let (tracking, _) = makeTypedArray(&heap, maxByteLength: 8, tracking: true)
    let (overResizable, _) = makeTypedArray(&heap, maxByteLength: 8)
    let fixedResult = heap.preventExtensions(fixed)
    let trackingResult = heap.preventExtensions(tracking)
    let overResizableResult = heap.preventExtensions(overResizable)
    #expect(fixedResult)
    #expect(!trackingResult)
    #expect(!overResizableResult)
  }

  @Test func setOnAnInheritingObjectDefinesItOnTheReceiver() throws {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap)
    let child = heap.rootedObject(prototype: typedArray)
    try heap.set(child, .index(0), .number(5))
    try heap.set(child, .index(9), .number(5))
    let element = heap.value(typedArray, .index(0))
    let defined = heap.getOwnProperty(child, .index(0))
    let skipped = heap.getOwnProperty(child, .index(9))
    #expect(element == .number(0))
    #expect(defined == .data(.number(5)))
    #expect(skipped == nil)
  }

  @Test func aTypedArrayKeepsItsBufferAlive() {
    var heap = JSHeap()
    let scope = heap.openRootScope()
    let prototype = heap.rootedObject()
    let buffer = heap.makeArrayBuffer(ArrayBufferData(byteLength: 1), prototype: prototype)
    let view = TypedArrayView(buffer: buffer, elementType: .uint8, byteOffset: 0, length: 1)
    _ = heap.root(.object(heap.makeTypedArray(view, prototype: prototype)))
    heap.collectGarbage()
    let buffersWhileRooted = heap.arrayBuffers.count
    heap.closeRootScope(scope)
    heap.collectGarbage()
    let buffersAfter = heap.arrayBuffers.count
    let viewsAfter = heap.typedArrays.count
    #expect(buffersWhileRooted == 1)
    #expect(buffersAfter == 0)
    #expect(viewsAfter == 0)
  }
}
