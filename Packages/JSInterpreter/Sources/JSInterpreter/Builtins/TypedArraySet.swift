import JSHeap

/// %TypedArray%.prototype.set (ECMA-262 section 23.2.3.26) and the two
/// operations it chooses between.
extension JSRuntime {
  /// %TypedArray%.prototype.set ( source [ , offset ] ).
  ///
  /// ECMA-262 section 23.2.3.26: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.set>
  static func typedArraySet(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "TypedArray.prototype.set"
    let target = try runtime.requireTypedArray(call.this, method)
    if let view = runtime.heap.typedArrayView(of: target) {
      try runtime.requireMutable(buffer: view.buffer, method)
    }
    let offset = try runtime.integerArgument(call, 1)
    if offset < 0 { throw runtime.makeError(.rangeError, "\(method): offset is out of bounds") }
    let source = runtime.argument(call, 0)
    if let sourceObject = source.object, runtime.heap.typedArrayView(of: sourceObject) != nil {
      try runtime.setFromTypedArray(target, offset: offset, sourceObject)
    } else {
      try runtime.setFromArrayLike(target, offset: offset, source)
    }
    return .undefined
  }

  /// The target's length, or a TypeError when it is out of bounds.
  private mutating func inBoundsLength(_ typedArray: JSObject) throws(JSThrow) -> Int {
    guard let length = heap.typedArrayLength(of: typedArray) else {
      throw makeError(.typeError, "The typed array is detached or out of bounds")
    }
    return length
  }

  /// The RangeError when `count` elements from `offset` do not fit.
  private mutating func checkFits(_ count: Int, offset: Double, length: Int) throws(JSThrow) {
    if offset == .infinity || Double(count) + offset > Double(length) {
      throw makeError(.rangeError, "The source is too large for the typed array")
    }
  }

  /// SetTypedArrayFromTypedArray ( target, targetOffset, source ): the
  /// source's bytes are read first, which is CloneArrayBuffer when both
  /// view one buffer.
  ///
  /// ECMA-262 section 23.2.3.26.1: <https://tc39.es/ecma262/#sec-settypedarrayfromtypedarray>
  mutating func setFromTypedArray(_ target: JSObject, offset: Double, _ source: JSObject)
    throws(JSThrow)
  {
    let targetLength = try inBoundsLength(target)
    let sourceLength = try inBoundsLength(source)
    try requireSameContentType(target, source)
    try checkFits(sourceLength, offset: offset, length: targetLength)
    guard let targetView = heap.typedArrayView(of: target),
      let sourceView = heap.typedArrayView(of: source),
      let sourceBytes = heap.arrayBufferData(of: sourceView.buffer)?.bytes
    else { return }
    let start = Int(offset)
    let sourceType = sourceView.elementType
    if sourceType == targetView.elementType {
      let targetIndex = start * sourceType.size + targetView.byteOffset
      let count = sourceLength * sourceType.size
      heap.withArrayBufferData(of: targetView.buffer) { data in
        data.bytes?.replaceSubrange(
          targetIndex..<targetIndex + count,
          with: sourceBytes[sourceView.byteOffset..<sourceView.byteOffset + count])
      }
      return
    }
    for index in 0..<sourceLength {
      let bits = sourceType.loadBits(
        from: sourceBytes, at: sourceView.byteOffset + index * sourceType.size)
      let value = heap.typedArrayValue(ofBits: bits, sourceType)
      heap.setTypedArrayElement(target, at: Double(start + index), value: value)
    }
  }

  /// SetTypedArrayFromArrayLike ( target, targetOffset, source ).
  ///
  /// ECMA-262 section 23.2.3.26.2: <https://tc39.es/ecma262/#sec-settypedarrayfromarraylike>
  mutating func setFromArrayLike(_ target: JSObject, offset: Double, _ source: JSValue)
    throws(JSThrow)
  {
    let targetLength = try inBoundsLength(target)
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let sourceObject = try toObject(source)
    _ = heap.root(.object(sourceObject))
    let sourceLength = try lengthOfArrayLike(sourceObject)
    try checkFits(sourceLength, offset: offset, length: targetLength)
    let start = Int(offset)
    for index in 0..<sourceLength {
      try countStep()
      let value = try get(sourceObject, .index(UInt32(index)), receiver: .object(sourceObject))
      try setTypedArrayElement(target, start + index, value)
    }
  }
}
