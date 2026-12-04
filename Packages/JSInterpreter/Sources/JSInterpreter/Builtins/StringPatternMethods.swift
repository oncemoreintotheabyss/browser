import JSHeap
import JSNumerics

/// The String.prototype methods that defer to a pattern's @@match,
/// @@matchAll, @@replace, @@search, or @@split, and otherwise work on
/// strings (ECMA-262 section 22.1.3).
extension JSRuntime {
  mutating func installStringPatternMethods(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "match", 1, context, Self.stringMatch)
    defineMethod(prototype, "matchAll", 1, context, Self.stringMatchAll)
    defineMethod(prototype, "replace", 2, context, Self.stringReplace)
    defineMethod(prototype, "replaceAll", 2, context, Self.stringReplaceAll)
    defineMethod(prototype, "search", 1, context, Self.stringSearch)
    defineMethod(prototype, "split", 2, context, Self.stringSplit)
  }

  /// GetMethod ( V, P ): undefined for null or undefined, else a function or
  /// a TypeError.
  ///
  /// ECMA-262 section 7.3.10: <https://tc39.es/ecma262/#sec-getmethod>
  mutating func getMethod(_ value: JSValue, _ key: PropertyKey) throws(JSThrow) -> JSValue {
    let method = try getValue(value, key)
    if method.isNullish { return .undefined }
    guard heap.isCallable(method) else {
      throw makeError(.typeError, "\(display(keyValue(key))) is not a function")
    }
    return method
  }

  /// Calls the argument's method for `symbol` with `this` and `extra`
  /// arguments when the argument is not null or undefined and has one.
  private mutating func deferToPattern(
    _ call: HostCall,
    _ symbol: JSSymbol,
    _ method: String,
    extra: [JSValue]
  ) throws(JSThrow) -> JSValue? {
    if call.this.isNullish { throw makeError(.typeError, "\(method) called on null or undefined") }
    let pattern = argument(call, 0)
    guard !pattern.isNullish else { return nil }
    let function = try getMethod(pattern, .symbol(symbol))
    guard !function.isUndefined else { return nil }
    return try callFunction(function, this: pattern, arguments: [call.this] + extra)
  }

  /// String.prototype.match ( regexp ).
  static func stringMatch(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let symbol = runtime.symbols.match
    if let result = try runtime.deferToPattern(call, symbol, "String.prototype.match", extra: []) {
      return result
    }
    return try runtime.invokeNewRegExp(call, flags: .undefined, symbol)
  }

  /// String.prototype.matchAll ( regexp ).
  static func stringMatchAll(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    try runtime.requireGlobalFlag(runtime.argument(call, 0), "String.prototype.matchAll")
    let symbol = runtime.symbols.matchAll
    if let result = try runtime.deferToPattern(call, symbol, "String.prototype.matchAll", extra: [])
    {
      return result
    }
    return try runtime.invokeNewRegExp(call, flags: .string(runtime.heap.makeString("g")), symbol)
  }

  /// String.prototype.search ( regexp ).
  static func stringSearch(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let symbol = runtime.symbols.search
    if let result = try runtime.deferToPattern(call, symbol, "String.prototype.search", extra: []) {
      return result
    }
    return try runtime.invokeNewRegExp(call, flags: .undefined, symbol)
  }

  /// The end of match, matchAll, and search: RegExpCreate ( regexp, flags )
  /// from the argument, then Invoke ( rx, symbol, « S » ).
  private mutating func invokeNewRegExp(_ call: HostCall, flags: JSValue, _ symbol: JSSymbol)
    throws(JSThrow) -> JSValue
  {
    let string = JSValue.string(try toString(call.this))
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(string)
    let regExp = try regExpCreate(argument(call, 0), flags: flags)
    _ = heap.root(regExp)
    let method = try getValue(regExp, .symbol(symbol))
    return try callFunction(method, this: regExp, arguments: [string])
  }

  /// RegExpCreate ( P, F ): the seam for RegExp objects, which do not exist
  /// yet.
  ///
  /// ECMA-262 section 22.2.3.1: <https://tc39.es/ecma262/#sec-regexpcreate>
  mutating func regExpCreate(_ pattern: JSValue, flags: JSValue) throws(JSThrow) -> JSValue {
    throw makeError(.typeError, "RegExp objects are not supported yet")
  }

  /// The check replaceAll and matchAll make on a regular expression: its
  /// `flags` must include `g`.
  mutating func requireGlobalFlag(_ value: JSValue, _ method: String) throws(JSThrow) {
    guard !value.isNullish, try isRegExp(value) else { return }
    let flags = try getValue(value, heap.propertyKey("flags"))
    if flags.isNullish { throw makeError(.typeError, "\(method) flags are null or undefined") }
    guard try stringUnits(flags).contains(UInt16(UInt8(ascii: "g"))) else {
      throw makeError(.typeError, "\(method) must be called with a global RegExp")
    }
  }
}
