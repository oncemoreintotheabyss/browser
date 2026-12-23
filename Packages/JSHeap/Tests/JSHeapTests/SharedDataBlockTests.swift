import Foundation
import Testing

@testable import JSHeap

/// A SharedArrayBuffer's data block (ECMA-262 section 25.2), which every
/// agent's heap reads and writes in place.
@Suite struct SharedDataBlockTests {
  /// A rooted Int32Array of `length` elements over `data`.
  func makeInt32Array(_ heap: inout JSHeap, over data: ArrayBufferData) -> JSObject {
    let prototype = heap.rootedObject()
    let buffer = heap.makeArrayBuffer(data, prototype: prototype)
    _ = heap.root(.object(buffer))
    let view = TypedArrayView(
      buffer: buffer, elementType: .int32, byteOffset: 0, length: data.byteLength / 4)
    let typedArray = heap.makeTypedArray(view, prototype: prototype)
    _ = heap.root(.object(typedArray))
    return typedArray
  }

  @Test func aSharedBufferHasABlockAndAnUnsharedOneHasNone() {
    let shared = ArrayBufferData(byteLength: 4, isShared: true)
    let unshared = ArrayBufferData(byteLength: 4)
    #expect(shared.sharedBlock != nil)
    #expect(shared.isShared)
    #expect(unshared.sharedBlock == nil)
    #expect(!unshared.isShared)
  }

  @Test func twoHeapsOverOneBlockSeeEachOthersWrites() throws {
    let data = ArrayBufferData(byteLength: 8, isShared: true)
    var first = JSHeap()
    var second = JSHeap()
    let firstArray = makeInt32Array(&first, over: data)
    let secondArray = makeInt32Array(&second, over: data)
    try first.set(firstArray, .index(1), .number(42))
    #expect(second.value(secondArray, .index(1)) == .number(42))
    try second.set(secondArray, .index(0), .number(7))
    #expect(first.value(firstArray, .index(0)) == .number(7))
  }

  @Test func aCopyOfTheDataWritesTheSameBlock() {
    var data = ArrayBufferData(byteLength: 2, isShared: true)
    let copy = data
    data.bytes?[1] = 9
    #expect(copy.bytes == [0, 9])
  }

  @Test func aBlockMadeForAnotherHeapKeepsItsLengthAndLimit() throws {
    let data = ArrayBufferData(byteLength: 4, maxByteLength: 16, isShared: true)
    let block = try #require(data.sharedBlock)
    let other = ArrayBufferData(sharedBlock: block, maxByteLength: 16)
    #expect(other.byteLength == 4)
    #expect(other.maxByteLength == 16)
    #expect(other.isShared)
  }

  @Test func growingTheBlockGrowsItForEveryHeap() {
    var data = ArrayBufferData(byteLength: 4, maxByteLength: 16, isShared: true)
    let copy = data
    data.bytes?.append(contentsOf: [0, 0, 0, 0])
    #expect(copy.byteLength == 8)
  }

  @Test func updatesUnderTheLockFromManyThreadsAreNotLost() throws {
    let data = ArrayBufferData(byteLength: 1, isShared: true)
    let block = try #require(data.sharedBlock)
    DispatchQueue.concurrentPerform(iterations: 8) { _ in
      for _ in 0..<100 {
        block.withCriticalSection { $0.bytes[0] &+= 1 }
      }
    }
    #expect(data.bytes == [UInt8(800 % 256)])
  }

  @Test func aWaiterWakesOnceNotified() throws {
    let data = ArrayBufferData(byteLength: 4, isShared: true)
    let block = try #require(data.sharedBlock)
    let waiter = SharedWaiter(byteIndex: 0)
    block.withCriticalSection { $0.waiters.append(waiter) }
    let notifier = Thread {
      Thread.sleep(forTimeInterval: 0.01)
      block.withCriticalSection { section in
        section.waiters.removeAll { $0 === waiter }
        waiter.isNotified = true
        section.wakeWaiters()
      }
    }
    notifier.start()
    let notified = block.withCriticalSection { section in
      section.wait(for: waiter, until: Date(timeIntervalSinceNow: 10))
    }
    #expect(notified)
  }

  @Test func aWaiterNobodyNotifiesTimesOut() throws {
    let data = ArrayBufferData(byteLength: 4, isShared: true)
    let block = try #require(data.sharedBlock)
    let waiter = SharedWaiter(byteIndex: 0)
    let notified = block.withCriticalSection { section in
      section.waiters.append(waiter)
      return section.wait(for: waiter, until: Date(timeIntervalSinceNow: 0.01))
    }
    #expect(!notified)
  }
}
