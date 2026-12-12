import JSHeap
import JSNumerics

/// The abstract operations of ArrayBuffer objects that built-ins share
/// (ECMA-262 section 25.1.3).
extension JSRuntime {
  /// The most bytes a data block may hold or grow to. CreateByteDataBlock
  /// throws a RangeError when it is impossible to make one; past this it
  /// is.
  static let maximumByteLength = 1 << 32

  /// ToIndex ( value ), with its RangeError.
  ///
  /// ECMA-262 section 7.1.24: <https://tc39.es/ecma262/#sec-toindex>
  mutating func toIndex(_ value: JSValue, _ what: String) throws(JSThrow) -> Int {
    guard let index = JSNumerics.toIndex(try toNumber(value)) else {
      throw makeError(.rangeError, "Invalid \(what)")
    }
    return index
  }

  /// AllocateArrayBuffer ( constructor, byteLength [ , maxByteLength ] ),
  /// and with `shared` AllocateSharedArrayBuffer.
  ///
  /// ECMA-262 section 25.1.3.1: <https://tc39.es/ecma262/#sec-allocatearraybuffer>
  /// and 25.2.2.1: <https://tc39.es/ecma262/#sec-allocatesharedarraybuffer>
  mutating func allocateArrayBuffer(
    _ constructor: JSValue,
    byteLength: Int,
    maxByteLength: Int? = nil,
    shared: Bool = false
  ) throws(JSThrow) -> JSObject {
    if let maxByteLength, byteLength > maxByteLength {
      throw makeError(.rangeError, "byteLength exceeds maxByteLength")
    }
    let prototype = try prototype(from: constructor) {
      shared ? $0[.sharedArrayBufferPrototype] : $0[.arrayBufferPrototype]
    }
    guard byteLength <= Self.maximumByteLength, maxByteLength ?? 0 <= Self.maximumByteLength
    else {
      throw makeError(.rangeError, "Array buffer allocation failed")
    }
    let data = ArrayBufferData(
      byteLength: byteLength, maxByteLength: maxByteLength, isShared: shared)
    return heap.makeArrayBuffer(data, prototype: prototype)
  }

  /// GetArrayBufferMaxByteLengthOption ( options ): nil for empty.
  ///
  /// ECMA-262 section 25.1.3.7: <https://tc39.es/ecma262/#sec-getarraybuffermaxbytelengthoption>
  mutating func maxByteLengthOption(_ options: JSValue) throws(JSThrow) -> Int? {
    guard let object = options.object else { return nil }
    let maxByteLength = try get(object, heap.propertyKey("maxByteLength"), receiver: options)
    if maxByteLength.isUndefined { return nil }
    return try toIndex(maxByteLength, "maxByteLength")
  }

  /// The `this` of an ArrayBuffer method (`shared` false) or a
  /// SharedArrayBuffer method (`shared` true), or a TypeError.
  mutating func thisArrayBuffer(_ call: HostCall, _ method: String, shared: Bool = false)
    throws(JSThrow) -> JSObject
  {
    guard let object = call.this.object, let data = heap.arrayBufferData(of: object),
      data.isShared == shared
    else {
      throw makeError(.typeError, "\(method) called on an incompatible receiver")
    }
    return object
  }

  /// DetachArrayBuffer ( arrayBuffer ): the buffer's bytes are gone, and
  /// every view of it sees length 0. For an embedder transferring the
  /// buffer, and for test262's `$262.detachArrayBuffer`. A TypeError for
  /// anything but an ArrayBuffer.
  ///
  /// ECMA-262 section 25.1.3.5: <https://tc39.es/ecma262/#sec-detacharraybuffer>
  public mutating func detachArrayBuffer(_ value: JSValue) throws(JSThrow) {
    guard let buffer = value.object, let data = heap.arrayBufferData(of: buffer), !data.isShared
    else {
      throw makeError(.typeError, "Only an ArrayBuffer can be detached")
    }
    if data.isImmutable {
      throw makeError(.typeError, "An immutable ArrayBuffer cannot be detached")
    }
    heap.withArrayBufferData(of: buffer) { $0.bytes = nil }
  }

  /// Copies `count` bytes from one buffer to another: CopyDataBlockBytes.
  ///
  /// ECMA-262 section 6.2.9.3: <https://tc39.es/ecma262/#sec-copydatablockbytes>
  mutating func copyBytes(
    from source: JSObject,
    at sourceOffset: Int,
    to target: JSObject,
    at targetOffset: Int,
    count: Int
  ) {
    guard count > 0, let bytes = heap.arrayBufferData(of: source)?.bytes else { return }
    heap.withArrayBufferData(of: target) { data in
      data.bytes?.replaceSubrange(
        targetOffset..<targetOffset + count, with: bytes[sourceOffset..<sourceOffset + count])
    }
  }
}
