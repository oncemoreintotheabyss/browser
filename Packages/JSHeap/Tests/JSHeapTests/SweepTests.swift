import Testing

@testable import JSHeap

/// What a sweep releases along with a dead object's row: its entries in the
/// heap's side tables, and nothing of a live object's.
@Suite struct SweepTests {
  @Test func deadObjectsReleaseTheirSideTableEntries() throws {
    var heap = JSHeap()
    let plain = heap.makeObject(prototype: nil)
    heap.setHostData(7, of: plain)
    let buffer = heap.makeArrayBuffer(
      ArrayBufferData(byteLength: 4, maxByteLength: nil), prototype: plain)
    let view = TypedArrayView(buffer: buffer, elementType: .uint8, byteOffset: 0, length: 4)
    _ = heap.makeTypedArray(view, prototype: plain)
    _ = heap.makeProxy(target: plain, handler: plain, call: nil)
    heap.collectGarbage()
    #expect(heap.hostData.isEmpty)
    #expect(heap.arrayBuffers.isEmpty)
    #expect(heap.typedArrays.isEmpty)
    #expect(heap.proxies.isEmpty)
  }

  @Test func aLiveArrayBufferKeepsItsDataWhileOthersDie() throws {
    var heap = JSHeap()
    let prototype = heap.rootedObject()
    let kept = heap.makeArrayBuffer(
      ArrayBufferData(byteLength: 2, maxByteLength: nil), prototype: prototype)
    _ = heap.root(.object(kept))
    for _ in 0..<3 {
      _ = heap.makeArrayBuffer(
        ArrayBufferData(byteLength: 1, maxByteLength: nil), prototype: prototype)
      _ = heap.makeObject(prototype: prototype)
    }
    heap.collectGarbage()
    #expect(heap.arrayBuffers.count == 1)
    #expect(heap.arrayBufferData(of: kept)?.bytes?.count == 2)
  }
}
