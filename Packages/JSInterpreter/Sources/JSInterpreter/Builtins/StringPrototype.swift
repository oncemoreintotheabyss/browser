import JSHeap
import JSNumerics

/// The String.prototype methods that read code units and slice (ECMA-262
/// section 22.1.3).
extension JSRuntime {
  mutating func installStringPrototype(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "at", 1, context, Self.stringAt)
    defineMethod(prototype, "charAt", 1, context, Self.stringCharAt)
    defineMethod(prototype, "charCodeAt", 1, context, Self.stringCharCodeAt)
    defineMethod(prototype, "codePointAt", 1, context, Self.stringCodePointAt)
    defineMethod(prototype, "concat", 1, context, Self.stringConcat)
    defineMethod(prototype, "slice", 2, context, Self.stringSlice)
    defineMethod(prototype, "substring", 2, context, Self.stringSubstring)
    defineMethod(prototype, "toString", 0, context, Self.stringValueOf)
    defineMethod(prototype, "valueOf", 0, context, Self.stringValueOf)
  }

  /// ToIntegerOrInfinity of an argument.
  mutating func integerArgument(_ call: HostCall, _ index: Int) throws(JSThrow) -> Double {
    toIntegerOrInfinity(try toNumber(argument(call, index)))
  }

  /// String.prototype.at ( index ).
  static func stringAt(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let units = try runtime.thisStringUnits(call, "String.prototype.at")
    let relative = try runtime.integerArgument(call, 0)
    let index = relative >= 0 ? relative : Double(units.count) + relative
    guard index >= 0, index < Double(units.count) else { return .undefined }
    return runtime.stringValue([units[Int(index)]])
  }

  /// String.prototype.charAt ( pos ).
  static func stringCharAt(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.charAt")
    let position = try runtime.integerArgument(call, 0)
    guard position >= 0, position < Double(units.count) else { return runtime.stringValue([]) }
    return runtime.stringValue([units[Int(position)]])
  }

  /// String.prototype.charCodeAt ( pos ).
  static func stringCharCodeAt(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.charCodeAt")
    let position = try runtime.integerArgument(call, 0)
    guard position >= 0, position < Double(units.count) else { return .number(.nan) }
    return .number(Double(units[Int(position)]))
  }

  /// String.prototype.codePointAt ( pos ).
  static func stringCodePointAt(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.codePointAt")
    let position = try runtime.integerArgument(call, 0)
    guard position >= 0, position < Double(units.count) else { return .undefined }
    return .number(Double(Self.codePoint(in: units, at: Int(position)).codePoint))
  }

  /// CodePointAt ( string, position ): the code point there and how many
  /// code units it takes. A lone surrogate is its own code point.
  ///
  /// ECMA-262 section 11.1.4: <https://tc39.es/ecma262/#sec-codepointat>
  static func codePoint(
    in units: some RandomAccessCollection<UInt16>,
    at position: Int
  ) -> (codePoint: UInt32, count: Int) {
    let pair = Array(units.dropFirst(position).prefix(2))
    let first = pair[0]
    guard (0xD800...0xDBFF).contains(first), pair.count == 2, (0xDC00...0xDFFF).contains(pair[1])
    else { return (UInt32(first), 1) }
    let second = pair[1]
    return ((UInt32(first) - 0xD800) * 0x400 + (UInt32(second) - 0xDC00) + 0x10000, 2)
  }

  /// String.prototype.concat ( ...args ).
  static func stringConcat(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    var units = try runtime.thisStringUnits(call, "String.prototype.concat")
    for argument in runtime.arguments(call) {
      units += try runtime.stringUnits(argument)
    }
    return runtime.stringValue(units)
  }

  /// String.prototype.slice ( start, end ).
  static func stringSlice(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let units = try runtime.thisStringUnits(call, "String.prototype.slice")
    let length = units.count
    let start = toClampedIndex(try runtime.toNumber(runtime.argument(call, 0)), length: length)
    let endArgument = runtime.argument(call, 1)
    let end =
      endArgument.isUndefined
      ? length : toClampedIndex(try runtime.toNumber(endArgument), length: length)
    guard start < end else { return runtime.stringValue([]) }
    return runtime.stringValue(units[start..<end])
  }

  /// String.prototype.substring ( start, end ).
  static func stringSubstring(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let units = try runtime.thisStringUnits(call, "String.prototype.substring")
    let length = Double(units.count)
    let start = min(max(try runtime.integerArgument(call, 0), 0), length)
    let endArgument = runtime.argument(call, 1)
    let end =
      endArgument.isUndefined ? length : min(max(try runtime.integerArgument(call, 1), 0), length)
    return runtime.stringValue(units[Int(min(start, end))..<Int(max(start, end))])
  }

  /// String.prototype.toString ( ) and String.prototype.valueOf ( ).
  static func stringValueOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .string(try runtime.thisStringValue(call.this, "String.prototype.valueOf"))
  }

  /// ThisStringValue ( value ).
  ///
  /// ECMA-262 section 22.1.3.35.1: <https://tc39.es/ecma262/#sec-thisstringvalue>
  mutating func thisStringValue(_ value: JSValue, _ method: String) throws(JSThrow) -> JSString {
    if let string = value.string ?? slotValue(of: value, .stringData)?.string { return string }
    throw makeError(.typeError, "\(method) requires that 'this' be a String")
  }
}
