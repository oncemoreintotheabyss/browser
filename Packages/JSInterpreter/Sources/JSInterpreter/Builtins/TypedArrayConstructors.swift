import JSHeap

/// The TypedArray constructors, `Int8Array` through `Float64Array`
/// (ECMA-262 section 23.2.5), which share one function told apart by the
/// element type in their host function data.
extension JSRuntime {
  /// TypedArray ( ...args ).
  ///
  /// ECMA-262 section 23.2.5.1: <https://tc39.es/ecma262/#sec-typedarray>
  static func typedArrayConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let type = TypedArrayElementType(rawValue: UInt8(call.data.number ?? 0)) ?? .uint8
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor \(typedArrayName(type)) requires 'new'")
    }
    let first = runtime.argument(call, 0)
    guard let source = first.object else {
      // ToIndex comes before the prototype is looked up.
      let length = call.argumentCount == 0 ? 0 : try runtime.toIndex(first, "typed array length")
      let prototype = try runtime.prototype(from: call.newTarget) {
        $0[.typedArrayPrototypeFor(type)]
      }
      return .object(try runtime.allocateTypedArray(type, prototype: prototype, length: length))
    }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.typedArrayPrototypeFor(type)]
    }
    let made: JSObject
    if runtime.heap.typedArrayView(of: source) != nil {
      made = try runtime.typedArrayFromTypedArray(type, prototype: prototype, source)
    } else if runtime.heap.arrayBufferData(of: source) != nil {
      made = try runtime.typedArrayFromArrayBuffer(
        type, prototype: prototype, source, runtime.argument(call, 1), runtime.argument(call, 2))
    } else {
      made = try runtime.typedArrayFromObject(type, prototype: prototype, source)
    }
    return .object(made)
  }

  /// InitializeTypedArrayFromTypedArray ( O, srcArray ).
  ///
  /// ECMA-262 section 23.2.5.1.2: <https://tc39.es/ecma262/#sec-initializetypedarrayfromtypedarray>
  mutating func typedArrayFromTypedArray(
    _ type: TypedArrayElementType,
    prototype: JSObject,
    _ source: JSObject
  ) throws(JSThrow) -> JSObject {
    guard let length = heap.typedArrayLength(of: source) else {
      throw makeError(.typeError, "The source typed array is detached or out of bounds")
    }
    let sourceType = elementType(of: source)
    if sourceType.isBigInt != type.isBigInt {
      throw makeError(.typeError, "Cannot mix BigInt and Number typed arrays")
    }
    let made = try allocateTypedArray(type, prototype: prototype, length: length)
    if sourceType == type, let view = heap.typedArrayView(of: source) {
      let target = heap.typedArrayView(of: made)?.buffer ?? view.buffer
      copyBytes(
        from: view.buffer, at: view.byteOffset, to: target, at: 0, count: length * type.size)
    } else {
      for index in 0..<length {
        heap.setTypedArrayElement(made, at: Double(index), value: typedArrayElement(source, index))
      }
    }
    return made
  }

  /// InitializeTypedArrayFromArrayBuffer ( O, buffer, byteOffset, length ).
  ///
  /// ECMA-262 section 23.2.5.1.3: <https://tc39.es/ecma262/#sec-initializetypedarrayfromarraybuffer>
  mutating func typedArrayFromArrayBuffer(
    _ type: TypedArrayElementType,
    prototype: JSObject,
    _ buffer: JSObject,
    _ byteOffset: JSValue,
    _ length: JSValue
  ) throws(JSThrow) -> JSObject {
    let offset = try toIndex(byteOffset, "typed array offset")
    if offset % type.size != 0 {
      throw makeError(.rangeError, "Start offset must be a multiple of \(type.size)")
    }
    let newLength = length.isUndefined ? nil : try toIndex(length, "typed array length")
    guard let data = heap.arrayBufferData(of: buffer), !data.isDetached else {
      throw makeError(.typeError, "Cannot construct a typed array on a detached ArrayBuffer")
    }
    let bufferByteLength = data.byteLength
    var view = TypedArrayView(buffer: buffer, elementType: type, byteOffset: offset, length: nil)
    if newLength == nil, !data.isFixedLength {
      if offset > bufferByteLength { throw makeError(.rangeError, "Start offset is too large") }
    } else if let newLength {
      if offset + newLength * type.size > bufferByteLength {
        throw makeError(.rangeError, "Invalid typed array length: \(newLength)")
      }
      view.length = newLength
    } else {
      if bufferByteLength % type.size != 0 {
        throw makeError(.rangeError, "Byte length must be a multiple of \(type.size)")
      }
      if offset > bufferByteLength { throw makeError(.rangeError, "Start offset is too large") }
      view.length = (bufferByteLength - offset) / type.size
    }
    return heap.makeTypedArray(view, prototype: prototype)
  }

  /// InitializeTypedArrayFromList and InitializeTypedArrayFromArrayLike:
  /// the values of an iterable, or else of an array-like.
  ///
  /// ECMA-262 sections 23.2.5.1.4 and 23.2.5.1.5:
  /// <https://tc39.es/ecma262/#sec-initializetypedarrayfromlist>
  mutating func typedArrayFromObject(
    _ type: TypedArrayElementType,
    prototype: JSObject,
    _ source: JSObject
  ) throws(JSThrow) -> JSObject {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let usingIterator = try get(source, .symbol(symbols.iterator), receiver: .object(source))
    if !usingIterator.isNullish {
      guard heap.isCallable(usingIterator) else {
        throw makeError(.typeError, "@@iterator is not a function")
      }
      let values =
        try hasOriginalArrayIteration(source, usingIterator)
        ? arrayValues(source) : valuesFromIterator(.object(source), method: usingIterator)
      let made = try allocateTypedArray(type, prototype: prototype, length: values.count)
      _ = heap.root(.object(made))
      for (index, value) in values.enumerated() {
        try countStep()
        try setTypedArrayElement(made, index, value)
      }
      return made
    }
    let length = try lengthOfArrayLike(source)
    let made = try allocateTypedArray(type, prototype: prototype, length: length)
    _ = heap.root(.object(made))
    for index in 0..<length {
      try countStep()
      let value = try get(source, .index(UInt32(index)), receiver: .object(source))
      try setTypedArrayElement(made, index, value)
    }
    return made
  }

  /// Whether iterating `source` with `method` is the built-in Array
  /// Iterator over an array, unchanged: %Array.prototype.values% and the
  /// original %ArrayIteratorPrototype%.next as a data property. Then
  /// `arrayValues` reads the same properties in the same order without
  /// making an iterator and a result object per element.
  func hasOriginalArrayIteration(_ source: JSObject, _ method: JSValue) -> Bool {
    let realm = currentRealm
    guard heap.isArray(source), method == .object(realm.arrayValues),
      let next = heap.getOwnProperty(realm.arrayIteratorPrototype, keys.next)?.value
    else { return false }
    return next == .object(realm[.arrayIteratorNext])
  }

  /// What the original Array Iterator produces: Get of each index below
  /// the length, which is read again before each step.
  mutating func arrayValues(_ source: JSObject) throws(JSThrow) -> [JSValue] {
    var values: [JSValue] = []
    var index = 0
    while index < (try lengthOfArrayLike(source)) {
      try countStep()
      let value = try get(source, .index(UInt32(index)), receiver: .object(source))
      _ = heap.root(value)
      values.append(value)
      index += 1
    }
    return values
  }

  /// IteratorToList ( GetIteratorFromMethod ( obj, method ) ), with the
  /// values rooted while user code runs.
  mutating func valuesFromIterator(_ iterable: JSValue, method: JSValue) throws(JSThrow)
    -> [JSValue]
  {
    let iterator = try callFunction(method, this: iterable, arguments: [])
    guard let iteratorObject = iterator.object else {
      throw makeError(.typeError, "The iterator is not an object")
    }
    _ = heap.root(iterator)
    let next = try get(iteratorObject, keys.next, receiver: iterator)
    _ = heap.root(next)
    var values: [JSValue] = []
    while true {
      try countStep()
      let result = try callFunction(next, this: iterator, arguments: [])
      guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
      _ = heap.root(result)
      if toBoolean(try getValue(result, keys.done)) { return values }
      let value = try getValue(result, keys.value)
      _ = heap.root(value)
      values.append(value)
    }
  }
}
