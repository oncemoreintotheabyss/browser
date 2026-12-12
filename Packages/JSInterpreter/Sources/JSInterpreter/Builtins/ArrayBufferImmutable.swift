import JSHeap
import JSNumerics

/// The immutable ArrayBuffer proposal's methods of ArrayBuffer.prototype:
/// `immutable`, `sliceToImmutable`, and `transferToImmutable`.
///
/// Proposal: <https://tc39.es/proposal-immutable-arraybuffer/>
extension JSRuntime {
  mutating func installImmutableArrayBufferBuiltins(
    _ prototype: JSObject, _ context: inout RealmContext
  ) {
    defineGetter(
      prototype, key: heap.propertyKey("immutable"), name: "immutable", context,
      Self.arrayBufferImmutable)
    defineMethod(prototype, "sliceToImmutable", 2, context, Self.arrayBufferSliceToImmutable)
    defineMethod(prototype, "transferToImmutable", 0, context, Self.arrayBufferTransferToImmutable)
  }

  /// get ArrayBuffer.prototype.immutable.
  static func arrayBufferImmutable(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let buffer = try runtime.thisArrayBuffer(call, "ArrayBuffer.prototype.immutable")
    return .boolean(runtime.heap.arrayBufferData(of: buffer)?.isImmutable ?? false)
  }

  /// ArrayBuffer.prototype.sliceToImmutable ( start, end ): a new immutable
  /// buffer with a copy of the bytes from `start` to `end`.
  static func arrayBufferSliceToImmutable(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let method = "ArrayBuffer.prototype.sliceToImmutable"
    let buffer = try runtime.thisArrayBuffer(call, method)
    try runtime.requireAttached(buffer, method)
    let length = runtime.heap.arrayBufferData(of: buffer)?.byteLength ?? 0
    let first = toClampedIndex(try runtime.toNumber(runtime.argument(call, 0)), length: length)
    let end = runtime.argument(call, 1)
    let final = end.isUndefined ? length : toClampedIndex(try runtime.toNumber(end), length: length)
    let newLength = max(final - first, 0)
    try runtime.requireAttached(buffer, method)
    let currentLength = runtime.heap.arrayBufferData(of: buffer)?.byteLength ?? 0
    if currentLength < final {
      throw runtime.makeError(.rangeError, "\(method): the buffer shrank below the slice's end")
    }
    let newBuffer = try runtime.allocateArrayBuffer(
      .object(runtime.currentRealm[.arrayBufferConstructor]), byteLength: newLength)
    runtime.copyBytes(from: buffer, at: first, to: newBuffer, at: 0, count: newLength)
    runtime.heap.withArrayBufferData(of: newBuffer) { $0.isImmutable = true }
    return .object(newBuffer)
  }

  /// ArrayBuffer.prototype.transferToImmutable ( [ newLength ] ).
  static func arrayBufferTransferToImmutable(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    .object(try runtime.copyAndDetach(call, "transferToImmutable", mode: .immutable))
  }
}
