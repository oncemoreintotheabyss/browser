import JSHeap
import JSNumerics

/// The Atomics object (ECMA-262 section 25.4).
extension JSRuntime {
  mutating func installAtomicsBuiltins(_ context: inout RealmContext) {
    let atomics = heap.makeObject(prototype: context.realm.objectPrototype)
    defineBuiltinProperty(
      context.realm.globalObject, heap.propertyKey("Atomics"), .object(atomics))
    defineToStringTag(atomics, "Atomics")
    defineMethod(atomics, "add", 3, context, Self.atomicReadModifyWrite("add") { $0 &+ $1 })
    defineMethod(atomics, "and", 3, context, Self.atomicReadModifyWrite("and") { $0 & $1 })
    defineMethod(atomics, "compareExchange", 4, context, Self.atomicsCompareExchange)
    defineMethod(atomics, "exchange", 3, context, Self.atomicReadModifyWrite("exchange") { $1 })
    defineMethod(atomics, "isLockFree", 1, context, Self.atomicsIsLockFree)
    defineMethod(atomics, "load", 2, context, Self.atomicsLoad)
    defineMethod(atomics, "notify", 3, context, Self.atomicsNotify)
    defineMethod(atomics, "or", 3, context, Self.atomicReadModifyWrite("or") { $0 | $1 })
    defineMethod(atomics, "pause", 0, context, Self.atomicsPause)
    defineMethod(atomics, "store", 3, context, Self.atomicsStore)
    defineMethod(atomics, "sub", 3, context, Self.atomicReadModifyWrite("sub") { $0 &- $1 })
    defineMethod(atomics, "wait", 4, context, Self.atomicsWait)
    defineMethod(atomics, "waitAsync", 4, context, Self.atomicsWaitAsync)
    defineMethod(atomics, "xor", 3, context, Self.atomicReadModifyWrite("xor") { $0 ^ $1 })
  }

  /// Atomics.compareExchange ( typedArray, index, expectedValue,
  /// replacementValue ): compares the element's bytes with the expected
  /// value's, as the element type stores it.
  ///
  /// ECMA-262 section 25.4.6: <https://tc39.es/ecma262/#sec-atomics.compareexchange>
  static func atomicsCompareExchange(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (typedArray, byteIndex) = try runtime.validateAtomicAccessOnIntegerTypedArray(
      runtime.argument(call, 0), runtime.argument(call, 1), "Atomics.compareExchange",
      forWriting: true)
    let expected = try runtime.atomicOperandBits(runtime.argument(call, 2), typedArray)
    let replacement = try runtime.atomicOperandBits(runtime.argument(call, 3), typedArray)
    try runtime.revalidateAtomicAccess(typedArray, byteIndex)
    let old = runtime.atomicLoadBits(typedArray, byteIndex)
    if old == expected { runtime.atomicStoreBits(typedArray, byteIndex, replacement) }
    return runtime.heap.typedArrayValue(ofBits: old, runtime.elementType(of: typedArray))
  }

  /// Atomics.isLockFree ( size ): true for 1, 2, 4, and 8 bytes.
  ///
  /// ECMA-262 section 25.4.8: <https://tc39.es/ecma262/#sec-atomics.islockfree>
  static func atomicsIsLockFree(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let size = toIntegerOrInfinity(try runtime.toNumber(runtime.argument(call, 0)))
    return .boolean([1, 2, 4, 8].contains(size))
  }

  /// Atomics.load ( typedArray, index ).
  ///
  /// ECMA-262 section 25.4.9: <https://tc39.es/ecma262/#sec-atomics.load>
  static func atomicsLoad(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, byteIndex) = try runtime.validateAtomicAccessOnIntegerTypedArray(
      runtime.argument(call, 0), runtime.argument(call, 1), "Atomics.load")
    try runtime.revalidateAtomicAccess(typedArray, byteIndex)
    let bits = runtime.atomicLoadBits(typedArray, byteIndex)
    return runtime.heap.typedArrayValue(ofBits: bits, runtime.elementType(of: typedArray))
  }

  /// Atomics.pause ( [ N ] ): a hint to spin-wait, which with one agent
  /// does nothing; a TypeError when N is given and not an integral Number.
  ///
  /// Proposal: <https://tc39.es/proposal-atomics-microwait/>
  static func atomicsPause(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let iterationNumber = runtime.argument(call, 0)
    if iterationNumber.isUndefined { return .undefined }
    guard let number = iterationNumber.number, number.isFinite,
      number == number.rounded(.towardZero)
    else {
      throw runtime.makeError(.typeError, "Atomics.pause takes an integral Number")
    }
    return .undefined
  }

  /// Atomics.store ( typedArray, index, value ): returns the value as
  /// converted, not as stored.
  ///
  /// ECMA-262 section 25.4.11: <https://tc39.es/ecma262/#sec-atomics.store>
  static func atomicsStore(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, byteIndex) = try runtime.validateAtomicAccessOnIntegerTypedArray(
      runtime.argument(call, 0), runtime.argument(call, 1), "Atomics.store", forWriting: true)
    let value = try runtime.atomicOperand(runtime.argument(call, 2), typedArray)
    try runtime.revalidateAtomicAccess(typedArray, byteIndex)
    let bits = runtime.heap.typedArrayBits(of: value, runtime.elementType(of: typedArray)) ?? 0
    runtime.atomicStoreBits(typedArray, byteIndex, bits)
    return value
  }
}
