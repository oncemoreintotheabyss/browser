import JSHeap
import JSNumerics

/// The Array.prototype methods that read elements and search
/// (ECMA-262 section 23.1.3).
extension JSRuntime {
  mutating func installArrayAccess(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "at", 1, context, Self.arrayAt)
    defineMethod(prototype, "includes", 1, context, Self.arrayIncludes)
    defineMethod(prototype, "indexOf", 1, context, Self.arrayIndexOf)
    defineMethod(prototype, "join", 1, context, Self.arrayJoin)
    defineMethod(prototype, "lastIndexOf", 1, context, Self.arrayLastIndexOf)
    defineMethod(prototype, "toLocaleString", 0, context, Self.arrayToLocaleString)
    defineMethod(prototype, "toString", 0, context, Self.arrayToString)
  }

  /// `this` as an object and its length, rooted for the rest of `scope`:
  /// how most Array.prototype methods start.
  mutating func thisArrayLike(_ call: HostCall) throws(JSThrow) -> (JSObject, Int) {
    let object = try toObject(call.this)
    _ = heap.root(.object(object))
    return (object, try lengthOfArrayLike(object))
  }

  /// Array.prototype.at ( index ).
  static func arrayAt(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let relative = try runtime.integerArgument(call, 0)
    let index = relative >= 0 ? relative : Double(length) + relative
    guard index >= 0, index < Double(length) else { return .undefined }
    return try runtime.element(object, Int(index))
  }

  /// The start of `includes` and `indexOf`: ToIntegerOrInfinity of
  /// `fromIndex`, counted from the end when negative; nil when no element
  /// can match.
  mutating func searchStart(_ call: HostCall, length: Int) throws(JSThrow) -> Int? {
    guard length > 0 else { return nil }
    let start = try integerArgument(call, 1)
    if start == .infinity { return nil }
    if start >= 0 { return start >= Double(length) ? nil : Int(start) }
    return max(length + Int(max(start, -Double(length))), 0)
  }

  /// Array.prototype.includes ( searchElement [ , fromIndex ] ).
  static func arrayIncludes(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    guard let start = try runtime.searchStart(call, length: length) else { return .false }
    let target = runtime.argument(call, 0)
    for index in start..<length {
      try runtime.countStep()
      if runtime.heap.sameValueZero(try runtime.element(object, index), target) { return .true }
    }
    return .false
  }

  /// Array.prototype.indexOf ( searchElement [ , fromIndex ] ).
  static func arrayIndexOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    guard let start = try runtime.searchStart(call, length: length) else { return .number(-1) }
    let target = runtime.argument(call, 0)
    for index in start..<length {
      try runtime.countStep()
      guard try runtime.hasElement(object, index) else { continue }
      let element = try runtime.element(object, index)
      if runtime.heap.isStrictlyEqual(element, target) { return .number(Double(index)) }
    }
    return .number(-1)
  }

  /// Array.prototype.lastIndexOf ( searchElement [ , fromIndex ] ).
  static func arrayLastIndexOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    guard length > 0 else { return .number(-1) }
    let from = call.argumentCount > 1 ? try runtime.integerArgument(call, 1) : Double(length - 1)
    if from == -.infinity { return .number(-1) }
    let start = from >= 0 ? min(from, Double(length - 1)) : Double(length) + from
    guard start >= 0 else { return .number(-1) }
    let target = runtime.argument(call, 0)
    for index in stride(from: Int(start), through: 0, by: -1) {
      try runtime.countStep()
      guard try runtime.hasElement(object, index) else { continue }
      let element = try runtime.element(object, index)
      if runtime.heap.isStrictlyEqual(element, target) { return .number(Double(index)) }
    }
    return .number(-1)
  }

  /// Array.prototype.join ( separator ).
  static func arrayJoin(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let separatorValue = runtime.argument(call, 0)
    let separator = separatorValue.isUndefined ? [0x2C] : try runtime.stringUnits(separatorValue)
    var units: [UInt16] = []
    for index in 0..<length {
      try runtime.countStep()
      if index > 0 { units += separator }
      let element = try runtime.element(object, index)
      if !element.isNullish { units += try runtime.stringUnits(element) }
    }
    return runtime.stringValue(units)
  }

  /// Array.prototype.toLocaleString ( [ locales [ , options ] ] ), as
  /// ECMA-402 replaces it: each element's `toLocaleString` gets both.
  ///
  /// ECMA-402 section 21.3.1: <https://tc39.es/ecma402/#sup-array.prototype.tolocalestring>
  static func arrayToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    var units: [UInt16] = []
    for index in 0..<length {
      try runtime.countStep()
      if index > 0 { units.append(0x2C) }
      let element = try runtime.element(object, index)
      guard !element.isNullish else { continue }
      let method = try runtime.getValue(element, runtime.heap.propertyKey("toLocaleString"))
      let localesAndOptions = [runtime.argument(call, 0), runtime.argument(call, 1)]
      units += try runtime.stringUnits(
        runtime.callFunction(method, this: element, arguments: localesAndOptions))
    }
    return runtime.stringValue(units)
  }

  /// Array.prototype.toString ( ): `join`, or Object.prototype.toString if
  /// there is none.
  ///
  /// ECMA-262 section 23.1.3.36: <https://tc39.es/ecma262/#sec-array.prototype.tostring>
  static func arrayToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let object = try runtime.toObject(call.this)
    let join = try runtime.get(object, runtime.heap.propertyKey("join"), receiver: .object(object))
    guard runtime.heap.isCallable(join) else { return try runtime.objectToString(.object(object)) }
    return try runtime.callFunction(join, this: .object(object), arguments: [])
  }
}
