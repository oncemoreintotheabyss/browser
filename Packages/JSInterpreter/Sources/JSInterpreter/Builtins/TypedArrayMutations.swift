import JSHeap
import JSNumerics

/// The methods of %TypedArray%.prototype that change the typed array in
/// place (ECMA-262 section 23.2.3): `copyWithin`, `fill`, `reverse`, and
/// `sort`. `set` is in `TypedArraySet.swift`.
extension JSRuntime {
  /// %TypedArray%.prototype.copyWithin ( target, start [ , end ] ): bytes
  /// are copied one at a time in the direction that leaves an overlap
  /// right, and no more of them than still fit in a buffer that shrank
  /// meanwhile, at either end.
  ///
  /// ECMA-262 section 23.2.3.6: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.copywithin>
  static func typedArrayCopyWithin(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let method = "TypedArray.prototype.copyWithin"
    let (typedArray, length) = try runtime.validateTypedArray(call.this, method, forWriting: true)
    let target = try runtime.clampedIndexArgument(call, 0, length: length)
    let start = try runtime.clampedIndexArgument(call, 1, length: length)
    let end = try runtime.clampedIndexArgument(call, 2, length: length, default: length)
    let countAsked = min(end - start, length - target)
    guard countAsked > 0 else { return call.this }
    let (_, currentLength) = try runtime.validateTypedArray(call.this, method)
    let count = min(countAsked, currentLength - start, currentLength - target)
    guard count > 0, let view = runtime.heap.typedArrayView(of: typedArray) else {
      return call.this
    }
    let size = view.elementType.size
    var source = start * size + view.byteOffset
    var destination = target * size + view.byteOffset
    var remaining = count * size
    var direction = 1
    if source < destination, destination < source + remaining {
      direction = -1
      source += remaining - 1
      destination += remaining - 1
    }
    runtime.heap.withArrayBufferData(of: view.buffer) { data in
      while remaining > 0 {
        let byte = data.bytes?[source] ?? 0
        data.bytes?[destination] = byte
        source += direction
        destination += direction
        remaining -= 1
      }
    }
    return call.this
  }

  /// A relative index argument (ToIntegerOrInfinity, counted from the end
  /// when negative) clamped to 0...length; `default`, if given, when
  /// undefined.
  mutating func clampedIndexArgument(
    _ call: HostCall,
    _ index: Int,
    length: Int,
    default fallback: Int? = nil
  ) throws(JSThrow) -> Int {
    let value = argument(call, index)
    if value.isUndefined, let fallback { return fallback }
    return toClampedIndex(try toNumber(value), length: length)
  }

  /// %TypedArray%.prototype.fill ( value [ , start [ , end ] ] ).
  ///
  /// ECMA-262 section 23.2.3.9: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.fill>
  static func typedArrayFill(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "TypedArray.prototype.fill"
    let (typedArray, length) = try runtime.validateTypedArray(call.this, method, forWriting: true)
    let value = try runtime.toElementValue(runtime.argument(call, 0), for: typedArray)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(value)
    let start = try runtime.clampedIndexArgument(call, 1, length: length)
    let end = try runtime.clampedIndexArgument(call, 2, length: length, default: length)
    let (_, currentLength) = try runtime.validateTypedArray(call.this, method)
    for index in start..<max(start, min(end, currentLength)) {
      runtime.heap.setTypedArrayElement(typedArray, at: Double(index), value: value)
    }
    return call.this
  }

  /// %TypedArray%.prototype.reverse ( ).
  ///
  /// ECMA-262 section 23.2.3.26: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.reverse>
  static func typedArrayReverse(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, length) = try runtime.validateTypedArray(
      call.this, "TypedArray.prototype.reverse", forWriting: true)
    for lower in 0..<(length / 2) {
      let upper = length - lower - 1
      let lowerValue = runtime.typedArrayElement(typedArray, lower)
      let upperValue = runtime.typedArrayElement(typedArray, upper)
      runtime.heap.setTypedArrayElement(typedArray, at: Double(lower), value: upperValue)
      runtime.heap.setTypedArrayElement(typedArray, at: Double(upper), value: lowerValue)
    }
    return call.this
  }

  /// %TypedArray%.prototype.sort ( comparator ): the elements are read
  /// first, sorted, and written back where the buffer still has room.
  ///
  /// ECMA-262 section 23.2.3.29: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.sort>
  static func typedArraySort(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "TypedArray.prototype.sort"
    let comparator = try runtime.comparatorArgument(call, method)
    let (typedArray, length) = try runtime.validateTypedArray(call.this, method, forWriting: true)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let items = runtime.rootedElements(typedArray, length: length)
    let sorted = try runtime.mergeSort(items, comparator, numeric: true)
    for (index, value) in sorted.enumerated() {
      runtime.heap.setTypedArrayElement(typedArray, at: Double(index), value: value)
    }
    return call.this
  }

  /// The elements below `length`, each rooted in the caller's root scope,
  /// since a BigInt element is a cell that a comparator's collection could
  /// otherwise free.
  mutating func rootedElements(_ typedArray: JSObject, length: Int) -> [JSValue] {
    (0..<length).map { index in
      let value = typedArrayElement(typedArray, index)
      _ = heap.root(value)
      return value
    }
  }
}
