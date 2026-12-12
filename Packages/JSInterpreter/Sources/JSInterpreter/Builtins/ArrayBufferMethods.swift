import JSHeap
import JSNumerics

/// The methods of ArrayBuffer.prototype that make or change buffers
/// (ECMA-262 section 25.1.6).
extension JSRuntime {
  /// ArrayBuffer.prototype.resize ( newLength ): new bytes are zero.
  ///
  /// ECMA-262 section 25.1.6.6: <https://tc39.es/ecma262/#sec-arraybuffer.prototype.resize>
  static func arrayBufferResize(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "ArrayBuffer.prototype.resize"
    let buffer = try runtime.thisArrayBuffer(call, method)
    guard let maxByteLength = runtime.heap.arrayBufferData(of: buffer)?.maxByteLength else {
      throw runtime.makeError(.typeError, "\(method) called on a fixed-length ArrayBuffer")
    }
    let newByteLength = try runtime.toIndex(runtime.argument(call, 0), "length")
    if runtime.heap.arrayBufferData(of: buffer)?.isDetached == true {
      throw runtime.makeError(.typeError, "\(method) called on a detached ArrayBuffer")
    }
    if newByteLength > maxByteLength {
      throw runtime.makeError(.rangeError, "\(method): length exceeds maxByteLength")
    }
    runtime.heap.withArrayBufferData(of: buffer) { data in
      let oldByteLength = data.byteLength
      if newByteLength < oldByteLength {
        data.bytes?.removeLast(oldByteLength - newByteLength)
      } else {
        data.bytes?.append(contentsOf: repeatElement(0, count: newByteLength - oldByteLength))
      }
    }
    return .undefined
  }

  /// ArrayBuffer.prototype.slice ( start, end ).
  ///
  /// ECMA-262 section 25.1.6.7: <https://tc39.es/ecma262/#sec-arraybuffer.prototype.slice>
  static func arrayBufferSlice(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "ArrayBuffer.prototype.slice"
    let buffer = try runtime.thisArrayBuffer(call, method)
    try runtime.requireAttached(buffer, method)
    let length = runtime.heap.arrayBufferData(of: buffer)?.byteLength ?? 0
    let first = toClampedIndex(try runtime.toNumber(runtime.argument(call, 0)), length: length)
    let end = runtime.argument(call, 1)
    let final = end.isUndefined ? length : toClampedIndex(try runtime.toNumber(end), length: length)
    let newLength = max(final - first, 0)
    let constructor = try runtime.speciesConstructor(
      buffer, default: runtime.currentRealm[.arrayBufferConstructor])
    let made = try runtime.constructFunction(constructor, arguments: [.number(Double(newLength))])
    guard let target = made.object, let data = runtime.heap.arrayBufferData(of: target),
      !data.isShared
    else {
      throw runtime.makeError(.typeError, "\(method): the species did not make an ArrayBuffer")
    }
    try runtime.requireAttached(target, method)
    try runtime.requireMutable(buffer: target, method)
    if target == buffer { throw runtime.makeError(.typeError, "\(method): the same buffer") }
    if data.byteLength < newLength {
      throw runtime.makeError(.typeError, "\(method): the species made too short a buffer")
    }
    try runtime.requireAttached(buffer, method)
    let currentLength = runtime.heap.arrayBufferData(of: buffer)?.byteLength ?? 0
    if first < currentLength {
      runtime.copyBytes(
        from: buffer, at: first, to: target, at: 0, count: min(newLength, currentLength - first))
    }
    return made
  }

  /// ArrayBuffer.prototype.transfer ( [ newLength ] ).
  ///
  /// ECMA-262 section 25.1.6.8: <https://tc39.es/ecma262/#sec-arraybuffer.prototype.transfer>
  static func arrayBufferTransfer(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .object(try runtime.copyAndDetach(call, "transfer", mode: .preserveResizability))
  }

  /// ArrayBuffer.prototype.transferToFixedLength ( [ newLength ] ).
  ///
  /// ECMA-262 section 25.1.6.9: <https://tc39.es/ecma262/#sec-arraybuffer.prototype.transfertofixedlength>
  static func arrayBufferTransferToFixed(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    .object(try runtime.copyAndDetach(call, "transferToFixedLength", mode: .fixedLength))
  }

  /// What ArrayBufferCopyAndDetach makes: a buffer as resizable as the
  /// old one, a fixed-length one, or an immutable one.
  enum CopyAndDetachMode {
    case fixedLength
    case immutable
    case preserveResizability
  }

  /// ArrayBufferCopyAndDetach ( arrayBuffer, newLength, mode ).
  ///
  /// ECMA-262 section 25.1.3.3: <https://tc39.es/ecma262/#sec-arraybuffercopyanddetach>
  mutating func copyAndDetach(_ call: HostCall, _ name: String, mode: CopyAndDetachMode)
    throws(JSThrow) -> JSObject
  {
    let method = "ArrayBuffer.prototype.\(name)"
    let buffer = try thisArrayBuffer(call, method)
    let newLength = argument(call, 0)
    let newByteLength =
      newLength.isUndefined
      ? heap.arrayBufferData(of: buffer)?.byteLength ?? 0 : try toIndex(newLength, "length")
    try requireAttached(buffer, method)
    try requireMutable(buffer: buffer, method)
    let maxByteLength =
      mode == .preserveResizability ? heap.arrayBufferData(of: buffer)?.maxByteLength : nil
    let newBuffer = try allocateArrayBuffer(
      .object(currentRealm[.arrayBufferConstructor]), byteLength: newByteLength,
      maxByteLength: maxByteLength)
    let copyLength = min(newByteLength, heap.arrayBufferData(of: buffer)?.byteLength ?? 0)
    copyBytes(from: buffer, at: 0, to: newBuffer, at: 0, count: copyLength)
    if mode == .immutable { heap.withArrayBufferData(of: newBuffer) { $0.isImmutable = true } }
    try detachArrayBuffer(.object(buffer))
    return newBuffer
  }

  /// A TypeError if the buffer is detached.
  mutating func requireAttached(_ buffer: JSObject, _ method: String) throws(JSThrow) {
    if heap.arrayBufferData(of: buffer)?.isDetached == true {
      throw makeError(.typeError, "\(method) called on a detached ArrayBuffer")
    }
  }

  /// A TypeError if `buffer` is immutable: what the write access mode asks
  /// of a view before it writes, and what every operation that changes a
  /// buffer asks.
  mutating func requireMutable(buffer: JSObject, _ method: String) throws(JSThrow) {
    guard heap.arrayBufferData(of: buffer)?.isImmutable == true else { return }
    throw makeError(.typeError, "\(method) cannot change an immutable ArrayBuffer")
  }
}
