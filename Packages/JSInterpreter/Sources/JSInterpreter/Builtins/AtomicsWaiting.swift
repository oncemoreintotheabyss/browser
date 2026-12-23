import Foundation
import JSHeap
import JSNumerics

/// The Atomics functions that wait and wake (ECMA-262 section 25.4). The
/// waiter lists are in each shared buffer's block, which every agent over
/// it shares.
extension JSRuntime {
  /// Atomics.notify ( typedArray, index, count ): the number of waiters
  /// woken, of this agent or any other.
  ///
  /// ECMA-262 section 25.4.15: <https://tc39.es/ecma262/#sec-atomics.notify>
  static func atomicsNotify(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let typedArray = try runtime.validateIntegerTypedArray(
      runtime.argument(call, 0), "Atomics.notify", waitable: true)
    let byteIndex = try runtime.validateAtomicAccess(typedArray, runtime.argument(call, 1))
    let count = runtime.argument(call, 2)
    let limit =
      count.isUndefined ? .infinity : max(toIntegerOrInfinity(try runtime.toNumber(count)), 0)
    guard let view = runtime.heap.typedArrayView(of: typedArray),
      let block = runtime.heap.arrayBufferData(of: view.buffer)?.sharedBlock
    else { return .number(0) }
    let woken = runtime.notifyWaiters(in: block, at: byteIndex, limit: limit)
    return .number(Double(woken))
  }

  /// Atomics.wait ( typedArray, index, value, timeout ): DoWait in sync
  /// mode. "not-equal" if the element is not `value`; otherwise the agent
  /// joins the location's waiter list and suspends until another agent
  /// notifies it ("ok") or the timeout passes ("timed-out"). An infinite
  /// timeout waits for as long as it takes.
  ///
  /// ECMA-262 section 25.4.3.14: <https://tc39.es/ecma262/#sec-dowait>
  static func atomicsWait(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, byteIndex) = try runtime.validateWait(call, "Atomics.wait")
    let expected = try runtime.atomicOperandBits(runtime.argument(call, 2), typedArray)
    let milliseconds = try runtime.waitTimeout(runtime.argument(call, 3))
    guard let view = runtime.heap.typedArrayView(of: typedArray),
      let block = runtime.heap.arrayBufferData(of: view.buffer)?.sharedBlock
    else { return .undefined }
    let deadline =
      milliseconds.isFinite ? Date(timeIntervalSinceNow: min(milliseconds / 1000, 1e9)) : nil
    let result = block.withCriticalSection { section in
      if view.elementType.loadBits(from: section.bytes, at: byteIndex) != expected {
        return "not-equal"
      }
      let waiter = SharedWaiter(byteIndex: byteIndex)
      section.waiters.append(waiter)
      return section.wait(for: waiter, until: deadline) ? "ok" : "timed-out"
    }
    return .string(runtime.heap.makeString(result))
  }

  /// DoWait's steps 1 to 4: an Int32Array or BigInt64Array on a shared
  /// buffer, and the byte index of the element.
  mutating func validateWait(_ call: HostCall, _ method: String) throws(JSThrow)
    -> (JSObject, Int)
  {
    let typedArray = try validateIntegerTypedArray(argument(call, 0), method, waitable: true)
    guard let view = heap.typedArrayView(of: typedArray),
      heap.arrayBufferData(of: view.buffer)?.isShared == true
    else {
      throw makeError(.typeError, "\(method) needs a typed array on a SharedArrayBuffer")
    }
    return (typedArray, try validateAtomicAccess(typedArray, argument(call, 1)))
  }

  /// DoWait's steps 8 and 9: the timeout in milliseconds, +∞ for NaN, and
  /// at least 0.
  mutating func waitTimeout(_ timeout: JSValue) throws(JSThrow) -> Double {
    let number = try toNumber(timeout)
    if number.isNaN { return .infinity }
    return max(number, 0)
  }
}
