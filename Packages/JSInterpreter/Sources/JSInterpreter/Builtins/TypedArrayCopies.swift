import JSHeap

/// The methods of %TypedArray%.prototype that make a new typed array
/// (ECMA-262 section 23.2.3): `slice` and `subarray` through the species,
/// and `toReversed`, `toSorted`, and `with` of the same type.
extension JSRuntime {
  /// %TypedArray%.prototype.slice ( start, end ).
  ///
  /// ECMA-262 section 23.2.3.27: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.slice>
  static func typedArraySlice(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "TypedArray.prototype.slice"
    let (typedArray, length) = try runtime.validateTypedArray(call.this, method)
    let start = try runtime.clampedIndexArgument(call, 0, length: length)
    var end = try runtime.clampedIndexArgument(call, 1, length: length, default: length)
    let made = try runtime.typedArraySpeciesCreate(
      typedArray, [.number(Double(max(end - start, 0)))], forWriting: true)
    guard end > start else { return .object(made) }
    let (_, currentLength) = try runtime.validateTypedArray(call.this, method)
    end = min(end, currentLength)
    guard end > start else { return .object(made) }
    let type = runtime.elementType(of: typedArray)
    guard type == runtime.elementType(of: made),
      let source = runtime.heap.typedArrayView(of: typedArray),
      let target = runtime.heap.typedArrayView(of: made)
    else {
      for (offset, index) in (start..<end).enumerated() {
        let value = runtime.typedArrayElement(typedArray, index)
        runtime.heap.setTypedArrayElement(made, at: Double(offset), value: value)
      }
      return .object(made)
    }
    runtime.copyBytesForward(
      from: source.buffer, at: source.byteOffset + start * type.size, to: target.buffer,
      at: target.byteOffset, count: (end - start) * type.size)
    return .object(made)
  }

  /// Copies bytes one at a time from the lowest, as `slice` does, so a
  /// species that views the same buffer sees the specification's result.
  mutating func copyBytesForward(
    from source: JSObject,
    at sourceOffset: Int,
    to target: JSObject,
    at targetOffset: Int,
    count: Int
  ) {
    guard source == target else {
      copyBytes(from: source, at: sourceOffset, to: target, at: targetOffset, count: count)
      return
    }
    heap.withArrayBufferData(of: source) { data in
      for step in 0..<count {
        let byte = data.bytes?[sourceOffset + step] ?? 0
        data.bytes?[targetOffset + step] = byte
      }
    }
  }

  /// %TypedArray%.prototype.subarray ( start, end ): a view of the same
  /// buffer, made by the species constructor.
  ///
  /// ECMA-262 section 23.2.3.30: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.subarray>
  static func typedArraySubarray(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let typedArray = try runtime.requireTypedArray(call.this, "TypedArray.prototype.subarray")
    guard let view = runtime.heap.typedArrayView(of: typedArray) else { return .undefined }
    let length = runtime.heap.typedArrayLength(of: typedArray) ?? 0
    let start = try runtime.clampedIndexArgument(call, 0, length: length)
    let beginByteOffset = view.byteOffset + start * view.elementType.size
    var arguments: [JSValue] = [.object(view.buffer), .number(Double(beginByteOffset))]
    if view.length != nil || !runtime.argument(call, 1).isUndefined {
      let end = try runtime.clampedIndexArgument(call, 1, length: length, default: length)
      arguments.append(.number(Double(max(end - start, 0))))
    }
    return .object(try runtime.typedArraySpeciesCreate(typedArray, arguments))
  }

  /// %TypedArray%.prototype.toReversed ( ).
  ///
  /// ECMA-262 section 23.2.3.33: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.toreversed>
  static func typedArrayToReversed(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (typedArray, length) = try runtime.validateTypedArray(
      call.this, "TypedArray.prototype.toReversed")
    let made = try runtime.typedArrayCreateSameType(typedArray, length: length)
    for index in 0..<length {
      let value = runtime.typedArrayElement(typedArray, length - 1 - index)
      runtime.heap.setTypedArrayElement(made, at: Double(index), value: value)
    }
    return .object(made)
  }

  /// %TypedArray%.prototype.toSorted ( comparator ).
  ///
  /// ECMA-262 section 23.2.3.34: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.tosorted>
  static func typedArrayToSorted(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "TypedArray.prototype.toSorted"
    let comparator = try runtime.comparatorArgument(call, method)
    let (typedArray, length) = try runtime.validateTypedArray(call.this, method)
    let made = try runtime.typedArrayCreateSameType(typedArray, length: length)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(made))
    let items = runtime.rootedElements(typedArray, length: length)
    let sorted = try runtime.mergeSort(items, comparator, numeric: true)
    for (index, value) in sorted.enumerated() {
      runtime.heap.setTypedArrayElement(made, at: Double(index), value: value)
    }
    return .object(made)
  }

  /// %TypedArray%.prototype.with ( index, value ).
  ///
  /// ECMA-262 section 23.2.3.37: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.with>
  static func typedArrayWith(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "TypedArray.prototype.with"
    let (typedArray, length) = try runtime.validateTypedArray(call.this, method)
    let relative = try runtime.integerArgument(call, 0)
    // Adding +0 turns -0 into +0, as ToIntegerOrInfinity does.
    let actual = (relative >= 0 ? relative : Double(length) + relative) + 0
    let replacement = try runtime.toElementValue(runtime.argument(call, 1), for: typedArray)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(replacement)
    guard runtime.heap.isValidIntegerIndex(typedArray, actual) else {
      throw runtime.makeError(.rangeError, "\(method): index out of range")
    }
    let made = try runtime.typedArrayCreateSameType(typedArray, length: length)
    for index in 0..<length {
      var value =
        Double(index) == actual
        ? replacement : runtime.typedArrayElement(typedArray, index)
      // An element the coercions shrank the array past reads as
      // undefined, which Set converts: NaN, or a TypeError for BigInts.
      if value.isUndefined {
        value = try runtime.toElementValue(value, for: made)
      }
      runtime.heap.setTypedArrayElement(made, at: Double(index), value: value)
    }
    return .object(made)
  }
}
