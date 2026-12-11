import JSNumerics

/// A typed array's internal slots: [[ViewedArrayBuffer]], the element type
/// ([[TypedArrayName]] and [[ContentType]]), [[ByteOffset]], and
/// [[ArrayLength]], which is nil for `auto`: a view of a resizable buffer
/// that tracks its length. [[ByteLength]] follows from them.
///
/// ECMA-262 section 10.4.5: <https://tc39.es/ecma262/#sec-typedarray-exotic-objects>
public struct TypedArrayView: Equatable, Sendable {
  public var buffer: JSObject
  public var elementType: TypedArrayElementType
  public var byteOffset: Int
  public var length: Int?

  public init(buffer: JSObject, elementType: TypedArrayElementType, byteOffset: Int, length: Int?) {
    self.buffer = buffer
    self.elementType = elementType
    self.byteOffset = byteOffset
    self.length = length
  }
}

extension JSHeap {
  /// A new typed array exotic object viewing `view.buffer`, which must be
  /// an ArrayBuffer or SharedArrayBuffer: what TypedArrayCreate makes once
  /// the interpreter has the prototype and the buffer.
  ///
  /// ECMA-262 section 10.4.5.11: <https://tc39.es/ecma262/#sec-typedarraycreate>
  public mutating func makeTypedArray(_ view: TypedArrayView, prototype: JSObject) -> JSObject {
    precondition(arrayBuffers[view.buffer.index] != nil, "A typed array views an ArrayBuffer")
    let typedArray = makeObject(kind: .typedArray, prototype: prototype)
    typedArrays[typedArray.index] = view
    return typedArray
  }

  /// The object's view, or nil if it is not a typed array.
  public func typedArrayView(of object: JSObject) -> TypedArrayView? {
    typedArrays[object.index]
  }

  /// TypedArrayLength of a typed array that is not out of bounds, or nil
  /// when IsTypedArrayOutOfBounds (a detached buffer included) or the
  /// object is not a typed array.
  ///
  /// ECMA-262 sections 10.4.5.12 and 10.4.5.14:
  /// <https://tc39.es/ecma262/#sec-istypedarrayoutofbounds>
  public func typedArrayLength(of object: JSObject) -> Int? {
    guard let view = typedArrays[object.index],
      let byteLength = arrayBuffers[view.buffer.index]?.bytes?.count,
      view.byteOffset <= byteLength
    else { return nil }
    guard let length = view.length else {
      return (byteLength - view.byteOffset) / view.elementType.size
    }
    return view.byteOffset + length * view.elementType.size <= byteLength ? length : nil
  }

  /// IsValidIntegerIndex ( O, index ).
  ///
  /// ECMA-262 section 10.4.5.15: <https://tc39.es/ecma262/#sec-isvalidintegerindex>
  public func isValidIntegerIndex(_ object: JSObject, _ index: Double) -> Bool {
    let isNegativeZero = index == 0 && index.sign == .minus
    guard index == index.rounded(.towardZero), !isNegativeZero, index >= 0,
      let length = typedArrayLength(of: object)
    else { return false }
    return index < Double(length)
  }

  /// TypedArrayGetElement ( O, index ): the element, or undefined when the
  /// index is not valid.
  ///
  /// ECMA-262 section 10.4.5.16: <https://tc39.es/ecma262/#sec-typedarraygetelement>
  public func typedArrayElement(_ object: JSObject, at index: Double) -> JSValue {
    guard isValidIntegerIndex(object, index), let view = typedArrays[object.index],
      let bytes = arrayBuffers[view.buffer.index]?.bytes
    else { return .undefined }
    let offset = view.byteOffset + Int(index) * view.elementType.size
    return .number(view.elementType.load(from: bytes, at: offset))
  }

  /// TypedArraySetElement ( O, index, value ) once the value is a Number:
  /// writes it if the index is valid, and does nothing otherwise.
  ///
  /// ECMA-262 section 10.4.5.17: <https://tc39.es/ecma262/#sec-typedarraysetelement>
  public mutating func setTypedArrayElement(_ object: JSObject, at index: Double, _ number: Double)
  {
    guard isValidIntegerIndex(object, index), let view = typedArrays[object.index] else { return }
    let offset = view.byteOffset + Int(index) * view.elementType.size
    view.elementType.store(number, into: &arrayBuffers[view.buffer.index]!.bytes!, at: offset)
  }

  /// TypedArraySetElement with any value: ToNumber first, which may run
  /// user code for an object, so an object is `needsNumber` for the
  /// interpreter to convert.
  mutating func setTypedArrayElement(
    _ object: JSObject, at index: Double, converting value: JSValue
  )
    throws(ObjectOperationError)
  {
    if value.isObject { throw .needsNumber }
    setTypedArrayElement(object, at: index, try toNumber(value))
  }

  /// IsTypedArrayFixedLength ( O ).
  ///
  /// ECMA-262 section 10.4.5.13: <https://tc39.es/ecma262/#sec-istypedarrayfixedlength>
  func isTypedArrayFixedLength(_ object: JSObject) -> Bool {
    guard let view = typedArrays[object.index], view.length != nil else { return false }
    guard let data = arrayBuffers[view.buffer.index] else { return false }
    return data.isFixedLength || data.isShared
  }

  /// CanonicalNumericIndexString of a key, when `object` is a typed array:
  /// the Number a typed array's internal methods treat the key as, or nil
  /// for a symbol, a key that is not canonical, or another kind of object.
  func typedArrayIndex(_ object: JSObject, _ key: PropertyKey) -> Double? {
    guard objects[object.index].kind == .typedArray else { return nil }
    if let index = key.arrayIndex { return Double(index) }
    guard let atom = key.atom else { return nil }
    let units = strings[atom.index].units
    // Number::toString starts with a digit, "-", "I" (Infinity), or "N" (NaN).
    guard let first = units.first,
      first == 0x2D || first == 0x49 || first == 0x4E || (0x30...0x39).contains(first)
    else { return nil }
    return canonicalNumericIndexString(units)
  }
}
