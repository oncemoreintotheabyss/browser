import JSHeap
import JSNumerics

/// The abstract operations of the Atomics object (ECMA-262 section
/// 25.4.3). A plain read or write of a shared buffer's bytes is one
/// critical section of its block; a read-modify-write takes one too.
extension JSRuntime {
  /// ValidateIntegerTypedArray ( typedArray, waitable ): the typed array,
  /// or a TypeError unless it is in bounds and its elements are integers
  /// (Int32 or BigInt64 when `waitable`). With `forWriting`, also a
  /// TypeError when it views an immutable buffer.
  ///
  /// ECMA-262 section 25.4.3.1: <https://tc39.es/ecma262/#sec-validateintegertypedarray>
  mutating func validateIntegerTypedArray(
    _ value: JSValue, _ method: String, waitable: Bool = false, forWriting: Bool = false
  ) throws(JSThrow) -> JSObject {
    let (typedArray, _) = try validateTypedArray(value, method, forWriting: forWriting)
    let type = elementType(of: typedArray)
    let allowed: Bool
    switch type {
    case .bigInt64, .int32: allowed = true
    case .bigUint64, .int16, .int8, .uint16, .uint32, .uint8: allowed = !waitable
    case .float16, .float32, .float64, .uint8Clamped: allowed = false
    }
    guard allowed else {
      throw makeError(.typeError, "\(method) does not work on a \(Self.typedArrayName(type))")
    }
    return typedArray
  }

  /// ValidateAtomicAccess ( taRecord, requestIndex ): the byte index in the
  /// buffer of element `requestIndex`, or a RangeError when it is past the
  /// end.
  ///
  /// ECMA-262 section 25.4.3.2: <https://tc39.es/ecma262/#sec-validateatomicaccess>
  mutating func validateAtomicAccess(_ typedArray: JSObject, _ requestIndex: JSValue)
    throws(JSThrow) -> Int
  {
    let length = heap.typedArrayLength(of: typedArray) ?? 0
    let accessIndex = try toIndex(requestIndex, "Atomics index")
    guard accessIndex < length, let view = heap.typedArrayView(of: typedArray) else {
      throw makeError(.rangeError, "Atomics index is out of range")
    }
    return accessIndex * view.elementType.size + view.byteOffset
  }

  /// ValidateAtomicAccessOnIntegerTypedArray ( typedArray, requestIndex ).
  ///
  /// ECMA-262 section 25.4.3.3: <https://tc39.es/ecma262/#sec-validateatomicaccessonintegertypedarray>
  mutating func validateAtomicAccessOnIntegerTypedArray(
    _ value: JSValue, _ requestIndex: JSValue, _ method: String, forWriting: Bool = false
  ) throws(JSThrow) -> (JSObject, Int) {
    let typedArray = try validateIntegerTypedArray(value, method, forWriting: forWriting)
    return (typedArray, try validateAtomicAccess(typedArray, requestIndex))
  }

  /// RevalidateAtomicAccess ( typedArray, byteIndexInBuffer ): after user
  /// code ran, a TypeError if the typed array went out of bounds, and a
  /// RangeError if the element is no longer in the buffer.
  ///
  /// ECMA-262 section 25.4.3.4: <https://tc39.es/ecma262/#sec-revalidateatomicaccess>
  mutating func revalidateAtomicAccess(_ typedArray: JSObject, _ byteIndex: Int)
    throws(JSThrow)
  {
    guard heap.typedArrayLength(of: typedArray) != nil,
      let view = heap.typedArrayView(of: typedArray)
    else {
      throw makeError(.typeError, "Atomics: the typed array is detached or out of bounds")
    }
    let bufferByteLength = heap.arrayBufferData(of: view.buffer)?.byteLength ?? 0
    if byteIndex >= bufferByteLength {
      throw makeError(.rangeError, "Atomics index is out of range")
    }
  }

  /// The value an Atomics function writes: ToBigInt for a BigInt typed
  /// array, ToIntegerOrInfinity for the others.
  mutating func atomicOperand(_ value: JSValue, _ typedArray: JSObject) throws(JSThrow)
    -> JSValue
  {
    if elementType(of: typedArray).isBigInt {
      return .bigInt(heap.makeBigInt(try toBigInt(value)))
    }
    return .number(toIntegerOrInfinity(try toNumber(value)) + 0)
  }

  /// The bits the element type stores an Atomics operand as, taken before
  /// any more user code runs, so a BigInt operand need not stay rooted.
  mutating func atomicOperandBits(_ value: JSValue, _ typedArray: JSObject) throws(JSThrow)
    -> UInt64
  {
    let operand = try atomicOperand(value, typedArray)
    return heap.typedArrayBits(of: operand, elementType(of: typedArray)) ?? 0
  }

  /// The bits of the element at `byteIndex`.
  func atomicLoadBits(_ typedArray: JSObject, _ byteIndex: Int) -> UInt64 {
    guard let view = heap.typedArrayView(of: typedArray),
      let bytes = heap.arrayBufferData(of: view.buffer)?.bytes
    else { return 0 }
    return view.elementType.loadBits(from: bytes, at: byteIndex)
  }

  /// Writes the low bits of `bits` to the element at `byteIndex`.
  mutating func atomicStoreBits(_ typedArray: JSObject, _ byteIndex: Int, _ bits: UInt64) {
    guard let view = heap.typedArrayView(of: typedArray) else { return }
    heap.withArrayBufferData(of: view.buffer) { data in
      guard data.bytes != nil else { return }
      view.elementType.storeBits(bits, into: &data.bytes!, at: byteIndex)
    }
  }

  /// Replaces the bits of the element at `byteIndex` with `update(old)` and
  /// returns the old bits, in one critical section of a shared buffer's
  /// block, so no other agent's access comes between the read and the
  /// write.
  mutating func atomicUpdateBits(
    _ typedArray: JSObject, _ byteIndex: Int, _ update: (UInt64) -> UInt64
  ) -> UInt64 {
    guard let view = heap.typedArrayView(of: typedArray) else { return 0 }
    let type = view.elementType
    func readModifyWrite(_ bytes: inout [UInt8]) -> UInt64 {
      let old = type.loadBits(from: bytes, at: byteIndex)
      type.storeBits(update(old), into: &bytes, at: byteIndex)
      return old
    }
    if let block = heap.arrayBufferData(of: view.buffer)?.sharedBlock {
      return block.withCriticalSection { section in readModifyWrite(&section.bytes) }
    }
    let old = heap.withArrayBufferData(of: view.buffer) { data -> UInt64 in
      guard data.bytes != nil else { return 0 }
      return readModifyWrite(&data.bytes!)
    }
    return old ?? 0
  }

  /// AtomicReadModifyWrite ( typedArray, index, value, op ): writes
  /// `combine(old, operand)` and returns the old value.
  ///
  /// ECMA-262 section 25.4.3.17: <https://tc39.es/ecma262/#sec-atomicreadmodifywrite>
  static func atomicReadModifyWrite(
    _ name: String, _ combine: @escaping @Sendable (UInt64, UInt64) -> UInt64
  ) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let method = "Atomics.\(name)"
      let (typedArray, byteIndex) = try runtime.validateAtomicAccessOnIntegerTypedArray(
        runtime.argument(call, 0), runtime.argument(call, 1), method, forWriting: true)
      let operand = try runtime.atomicOperandBits(runtime.argument(call, 2), typedArray)
      try runtime.revalidateAtomicAccess(typedArray, byteIndex)
      let old = runtime.atomicUpdateBits(typedArray, byteIndex) { combine($0, operand) }
      return runtime.heap.typedArrayValue(ofBits: old, runtime.elementType(of: typedArray))
    }
  }
}
