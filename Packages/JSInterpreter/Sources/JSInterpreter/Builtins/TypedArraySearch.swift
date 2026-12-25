import JSHeap

/// The methods of %TypedArray%.prototype that read elements without a
/// callback (ECMA-262 section 23.2.3): `at`, the searches, `join`, and
/// `toLocaleString`. Each is its Array counterpart over TypedArrayLength
/// after ValidateTypedArray.
extension JSRuntime {
  /// %TypedArray%.prototype.at ( index ).
  ///
  /// ECMA-262 section 23.2.3.1: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.at>
  static func typedArrayAt(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, length) = try runtime.validateTypedArray(
      call.this, "TypedArray.prototype.at")
    let relative = try runtime.integerArgument(call, 0)
    let index = relative >= 0 ? relative : Double(length) + relative
    guard index >= 0, index < Double(length) else { return .undefined }
    return runtime.typedArrayElement(typedArray, Int(index))
  }

  /// %TypedArray%.prototype.includes ( searchElement [ , fromIndex ] ).
  ///
  /// ECMA-262 section 23.2.3.16: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.includes>
  static func typedArrayIncludes(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, length) = try runtime.validateTypedArray(
      call.this, "TypedArray.prototype.includes")
    guard let start = try runtime.searchStart(call, length: length) else { return .false }
    let target = runtime.argument(call, 0)
    for index in start..<length {
      try runtime.countStep()
      let element = runtime.typedArrayElement(typedArray, index)
      if runtime.heap.sameValueZero(element, target) { return .true }
    }
    return .false
  }

  /// %TypedArray%.prototype.indexOf ( searchElement [ , fromIndex ] ).
  ///
  /// ECMA-262 section 23.2.3.17: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.indexof>
  static func typedArrayIndexOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, length) = try runtime.validateTypedArray(
      call.this, "TypedArray.prototype.indexOf")
    guard let start = try runtime.searchStart(call, length: length) else { return .number(-1) }
    let target = runtime.argument(call, 0)
    for index in start..<length {
      try runtime.countStep()
      // HasProperty: an element past a shrunk or detached buffer is absent.
      guard runtime.heap.isValidIntegerIndex(typedArray, Double(index)) else { continue }
      let element = runtime.typedArrayElement(typedArray, index)
      if runtime.heap.isStrictlyEqual(element, target) { return .number(Double(index)) }
    }
    return .number(-1)
  }

  /// %TypedArray%.prototype.lastIndexOf ( searchElement [ , fromIndex ] ).
  ///
  /// ECMA-262 section 23.2.3.20: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.lastindexof>
  static func typedArrayLastIndexOf(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (typedArray, length) = try runtime.validateTypedArray(
      call.this, "TypedArray.prototype.lastIndexOf")
    guard length > 0 else { return .number(-1) }
    let from = call.argumentCount > 1 ? try runtime.integerArgument(call, 1) : Double(length - 1)
    if from == -.infinity { return .number(-1) }
    let start = from >= 0 ? min(from, Double(length - 1)) : Double(length) + from
    guard start >= 0 else { return .number(-1) }
    let target = runtime.argument(call, 0)
    for index in stride(from: Int(start), through: 0, by: -1) {
      try runtime.countStep()
      guard runtime.heap.isValidIntegerIndex(typedArray, Double(index)) else { continue }
      let element = runtime.typedArrayElement(typedArray, index)
      if runtime.heap.isStrictlyEqual(element, target) { return .number(Double(index)) }
    }
    return .number(-1)
  }

  /// %TypedArray%.prototype.join ( separator ): an element read as
  /// undefined (past a shrunk buffer) joins as the empty string.
  ///
  /// ECMA-262 section 23.2.3.18: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.join>
  static func typedArrayJoin(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (typedArray, length) = try runtime.validateTypedArray(
      call.this, "TypedArray.prototype.join")
    let separatorValue = runtime.argument(call, 0)
    let separator = separatorValue.isUndefined ? [0x2C] : try runtime.stringUnits(separatorValue)
    var units: [UInt16] = []
    for index in 0..<length {
      try runtime.countStep()
      if index > 0 { units += separator }
      let element = runtime.typedArrayElement(typedArray, index)
      if !element.isUndefined { units += try runtime.stringUnits(element) }
    }
    return runtime.stringValue(units)
  }

  /// %TypedArray%.prototype.toLocaleString ( [ locales [ , options ] ] ),
  /// with ECMA-402's Array.prototype.toLocaleString's steps: each element's
  /// `toLocaleString` gets both.
  ///
  /// ECMA-262 section 23.2.3.32: <https://tc39.es/ecma262/#sec-%typedarray%.prototype.tolocalestring>
  static func typedArrayToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (typedArray, length) = try runtime.validateTypedArray(
      call.this, "TypedArray.prototype.toLocaleString")
    var units: [UInt16] = []
    for index in 0..<length {
      try runtime.countStep()
      if index > 0 { units.append(0x2C) }
      let element = runtime.typedArrayElement(typedArray, index)
      guard !element.isNullish else { continue }
      let method = try runtime.getValue(element, runtime.heap.propertyKey("toLocaleString"))
      let localesAndOptions = [runtime.argument(call, 0), runtime.argument(call, 1)]
      units += try runtime.stringUnits(
        runtime.callFunction(method, this: element, arguments: localesAndOptions))
    }
    return runtime.stringValue(units)
  }
}
