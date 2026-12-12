import JSHeap
import JSNumerics

/// The abstract operations of TypedArray objects that built-ins share
/// (ECMA-262 sections 23.2.4 and 10.4.5).
extension JSRuntime {
  /// The constructor name of an element type: [[TypedArrayName]].
  static func typedArrayName(_ type: TypedArrayElementType) -> String {
    switch type {
    case .bigInt64: "BigInt64Array"
    case .bigUint64: "BigUint64Array"
    case .float16: "Float16Array"
    case .float32: "Float32Array"
    case .float64: "Float64Array"
    case .int16: "Int16Array"
    case .int32: "Int32Array"
    case .int8: "Int8Array"
    case .uint16: "Uint16Array"
    case .uint32: "Uint32Array"
    case .uint8: "Uint8Array"
    case .uint8Clamped: "Uint8ClampedArray"
    }
  }

  /// ValidateTypedArray ( O, order, accessMode ): the typed array and its
  /// length, or a TypeError if `value` is not a typed array, is out of
  /// bounds, or is to be written and views an immutable buffer.
  ///
  /// ECMA-262 section 23.2.4.4: <https://tc39.es/ecma262/#sec-validatetypedarray>
  mutating func validateTypedArray(_ value: JSValue, _ method: String, forWriting: Bool = false)
    throws(JSThrow) -> (JSObject, Int)
  {
    let typedArray = try requireTypedArray(value, method)
    if forWriting, let view = heap.typedArrayView(of: typedArray) {
      try requireMutable(buffer: view.buffer, method)
    }
    guard let length = heap.typedArrayLength(of: typedArray) else {
      throw makeError(.typeError, "\(method): the typed array is detached or out of bounds")
    }
    return (typedArray, length)
  }

  /// RequireInternalSlot ( O, [[TypedArrayName]] ).
  mutating func requireTypedArray(_ value: JSValue, _ method: String) throws(JSThrow) -> JSObject {
    guard let object = value.object, heap.typedArrayView(of: object) != nil else {
      throw makeError(.typeError, "\(method) called on a value that is not a typed array")
    }
    return object
  }

  /// The element type of a typed array; Uint8 for anything else, which
  /// callers have already ruled out.
  func elementType(of typedArray: JSObject) -> TypedArrayElementType {
    heap.typedArrayView(of: typedArray)?.elementType ?? .uint8
  }

  /// TypedArrayCreateFromConstructor ( constructor, argumentList,
  /// accessMode ).
  ///
  /// ECMA-262 section 23.2.4.2: <https://tc39.es/ecma262/#sec-typedarraycreatefromconstructor>
  mutating func typedArrayCreate(
    _ constructor: JSValue,
    _ arguments: [JSValue],
    forWriting: Bool = false
  ) throws(JSThrow) -> JSObject {
    let made = try constructFunction(constructor, arguments: arguments)
    let (typedArray, length) = try validateTypedArray(
      made, "The typed array constructor", forWriting: forWriting)
    if arguments.count == 1, let wanted = arguments[0].number, Double(length) < wanted {
      throw makeError(.typeError, "The typed array constructor made too short an array")
    }
    return typedArray
  }

  /// TypedArraySpeciesCreate ( exemplar, argumentList, accessMode ).
  ///
  /// ECMA-262 section 23.2.4.1: <https://tc39.es/ecma262/#sec-typedarrayspeciescreate>
  mutating func typedArraySpeciesCreate(
    _ exemplar: JSObject,
    _ arguments: [JSValue],
    forWriting: Bool = false
  ) throws(JSThrow) -> JSObject {
    let fallback = currentRealm[.typedArrayConstructorFor(elementType(of: exemplar))]
    let constructor = try speciesConstructor(exemplar, default: fallback)
    let made = try typedArrayCreate(constructor, arguments, forWriting: forWriting)
    try requireSameContentType(made, exemplar)
    return made
  }

  /// TypedArrayCreateSameType ( exemplar, argumentList ).
  ///
  /// ECMA-262 section 23.2.4.3: <https://tc39.es/ecma262/#sec-typedarray-create-same-type>
  mutating func typedArrayCreateSameType(_ exemplar: JSObject, length: Int) throws(JSThrow)
    -> JSObject
  {
    let constructor = currentRealm[.typedArrayConstructorFor(elementType(of: exemplar))]
    return try typedArrayCreate(.object(constructor), [.number(Double(length))])
  }

  /// A new typed array of `length` elements over a new ArrayBuffer:
  /// AllocateTypedArray with a length, once the prototype is known.
  ///
  /// ECMA-262 section 23.2.5.1.1: <https://tc39.es/ecma262/#sec-allocatetypedarraybuffer>
  mutating func allocateTypedArray(
    _ type: TypedArrayElementType,
    prototype: JSObject,
    length: Int
  ) throws(JSThrow) -> JSObject {
    guard length <= Self.maximumByteLength / type.size else {
      throw makeError(.rangeError, "Invalid typed array length: \(length)")
    }
    let constructor = JSValue.object(currentRealm[.arrayBufferConstructor])
    let buffer = try allocateArrayBuffer(constructor, byteLength: length * type.size)
    let view = TypedArrayView(buffer: buffer, elementType: type, byteOffset: 0, length: length)
    return heap.makeTypedArray(view, prototype: prototype)
  }

  /// CanonicalNumericIndexString of a property key: the Number a typed
  /// array treats it as, or nil.
  ///
  /// ECMA-262 section 7.1.21: <https://tc39.es/ecma262/#sec-canonicalnumericindexstring>
  func numericIndex(_ key: PropertyKey) -> Double? {
    if let index = key.arrayIndex { return Double(index) }
    guard let atom = key.atom else { return nil }
    return canonicalNumericIndexString(heap.codeUnits(of: atom))
  }

  /// The element at `index`, undefined once out of bounds: `! Get(O, k)`.
  func typedArrayElement(_ typedArray: JSObject, _ index: Int) -> JSValue {
    heap.typedArrayElement(typedArray, at: Double(index))
  }

  /// `? Set(O, k, value, true)` on a typed array: ToNumber or ToBigInt,
  /// then the write if the index is still valid.
  mutating func setTypedArrayElement(_ typedArray: JSObject, _ index: Int, _ value: JSValue)
    throws(JSThrow)
  {
    let converted = try toElementValue(value, for: typedArray)
    heap.setTypedArrayElement(typedArray, at: Double(index), value: converted)
  }

  /// The conversion TypedArraySetElement makes first: ToBigInt for a typed
  /// array whose content type is BigInt, ToNumber for the others.
  ///
  /// ECMA-262 section 10.4.5.17: <https://tc39.es/ecma262/#sec-typedarraysetelement>
  mutating func toElementValue(_ value: JSValue, for typedArray: JSObject) throws(JSThrow)
    -> JSValue
  {
    try toElementValue(value, elementType(of: typedArray))
  }

  /// ToBigInt for a BigInt element type, ToNumber for the others.
  mutating func toElementValue(_ value: JSValue, _ type: TypedArrayElementType) throws(JSThrow)
    -> JSValue
  {
    if type.isBigInt { return .bigInt(heap.makeBigInt(try toBigInt(value))) }
    return .number(try toNumber(value))
  }

  /// The TypeError when two typed arrays' [[ContentType]]s differ: one
  /// holds BigInts and the other Numbers.
  mutating func requireSameContentType(_ first: JSObject, _ second: JSObject) throws(JSThrow) {
    if elementType(of: first).isBigInt != elementType(of: second).isBigInt {
      throw makeError(.typeError, "Cannot mix BigInt and Number typed arrays")
    }
  }
}
