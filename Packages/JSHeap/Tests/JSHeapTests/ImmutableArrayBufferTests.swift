import Testing

@testable import JSHeap

/// A typed array over an immutable ArrayBuffer (the immutable ArrayBuffer
/// proposal's changes to ECMA-262 section 10.4.5): its elements are
/// read-only, non-configurable data properties.
@Suite struct ImmutableArrayBufferTests {
  /// A rooted Uint8Array of `[1, 2]` over an immutable buffer.
  func makeImmutableTypedArray(_ heap: inout JSHeap) -> JSObject {
    let prototype = heap.rootedObject()
    var data = ArrayBufferData(byteLength: 2)
    data.bytes = [1, 2]
    data.isImmutable = true
    let buffer = heap.makeArrayBuffer(data, prototype: prototype)
    _ = heap.root(.object(buffer))
    let view = TypedArrayView(buffer: buffer, elementType: .uint8, byteOffset: 0, length: 2)
    let typedArray = heap.makeTypedArray(view, prototype: prototype)
    _ = heap.root(.object(typedArray))
    return typedArray
  }

  @Test func anElementIsANonWritableNonConfigurableDataProperty() {
    var heap = JSHeap()
    let typedArray = makeImmutableTypedArray(&heap)
    let own = heap.getOwnProperty(typedArray, .index(0))
    #expect(own == .data(.number(1), writable: false, enumerable: true, configurable: false))
  }

  @Test func setFailsAndLeavesTheElement() throws {
    var heap = JSHeap()
    let typedArray = makeImmutableTypedArray(&heap)
    let inRange = try heap.set(typedArray, .index(0), .number(9))
    let outOfRange = try heap.set(typedArray, .index(5), .number(9))
    #expect(inRange == .completed(false))
    #expect(outOfRange == .completed(false))
    #expect(heap.value(typedArray, .index(0)) == .number(1))
  }

  @Test func defineOwnPropertyAcceptsOnlyTheCurrentDescriptor() throws {
    var heap = JSHeap()
    let typedArray = makeImmutableTypedArray(&heap)
    let same = try heap.defineOwnProperty(
      typedArray, .index(1), .data(.number(2), writable: false, configurable: false))
    let changed = try heap.defineOwnProperty(
      typedArray, .index(1), .data(.number(3), writable: false, configurable: false))
    let writable = try heap.defineOwnProperty(typedArray, .index(1), .data(.number(2)))
    let readOnly = try heap.defineOwnProperty(
      typedArray, .index(1), PropertyDescriptor(writable: false))
    #expect(same)
    #expect(readOnly)
    #expect(!changed)
    #expect(!writable)
    #expect(heap.value(typedArray, .index(1)) == .number(2))
  }
}
