import Foundation
import JSHeap
import JSNumerics

/// The Atomics functions that wait and wake (ECMA-262 section 25.4), with
/// the one agent this runtime has: no other agent can change a value it
/// waits on or notify it.
extension JSRuntime {
  /// Atomics.notify ( typedArray, index, count ): the number of waiters
  /// woken. The only waiters are the `Atomics.waitAsync` ones of this
  /// agent.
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
      runtime.heap.arrayBufferData(of: view.buffer)?.isShared == true
    else { return .number(0) }
    let woken = runtime.notifyWaiters(on: view.buffer, at: byteIndex, limit: limit)
    return .number(Double(woken))
  }

  /// Atomics.wait ( typedArray, index, value, timeout ): DoWait in sync
  /// mode. "not-equal" if the element is not `value`; otherwise the agent
  /// sleeps for the timeout and returns "timed-out", since nothing else can
  /// notify it.
  ///
  /// ECMA-262 section 25.4.3.14: <https://tc39.es/ecma262/#sec-dowait>
  static func atomicsWait(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, byteIndex) = try runtime.validateWait(call, "Atomics.wait")
    let expected = try runtime.atomicOperandBits(runtime.argument(call, 2), typedArray)
    let milliseconds = try runtime.waitTimeout(runtime.argument(call, 3))
    if runtime.atomicLoadBits(typedArray, byteIndex) != expected {
      return .string(runtime.heap.makeString("not-equal"))
    }
    guard milliseconds.isFinite else {
      throw runtime.makeError(
        .typeError, "Atomics.wait would wait forever: no other agent can notify it")
    }
    Thread.sleep(forTimeInterval: milliseconds / 1000)
    return .string(runtime.heap.makeString("timed-out"))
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
