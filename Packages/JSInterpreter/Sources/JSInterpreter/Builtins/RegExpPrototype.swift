import JSHeap

/// RegExp.prototype's accessors, `exec`, `test`, and `toString` (ECMA-262
/// section 22.2.6).
extension JSRuntime {
  /// The flag accessors: name, then flag character, in `flags` order.
  static let regExpFlagAccessors: [(String, Character)] = [
    ("hasIndices", "d"), ("global", "g"), ("ignoreCase", "i"), ("multiline", "m"),
    ("dotAll", "s"), ("unicode", "u"), ("unicodeSets", "v"), ("sticky", "y"),
  ]

  mutating func installRegExpPrototype(_ prototype: JSObject, _ context: RealmContext) {
    for (name, flag) in Self.regExpFlagAccessors {
      defineGetter(
        prototype, key: heap.propertyKey(name), name: name, context,
        Self.regExpFlagGetter(flag, name))
    }
    defineGetter(
      prototype, key: heap.propertyKey("flags"), name: "flags", context, Self.regExpFlags)
    defineGetter(
      prototype, key: heap.propertyKey("source"), name: "source", context, Self.regExpSource)
    defineMethod(prototype, "exec", 1, context, Self.regExpExecMethod)
    defineMethod(prototype, "test", 1, context, Self.regExpTest)
    defineMethod(prototype, "toString", 0, context, Self.regExpToString)
  }

  /// The [[OriginalFlags]] of `this` for an accessor: nil for
  /// %RegExp.prototype% itself, which answers undefined, and a TypeError
  /// for any other object without them.
  private mutating func accessorFlags(_ call: HostCall, _ name: String) throws(JSThrow)
    -> InternalSlots?
  {
    guard let object = call.this.object else {
      throw makeError(.typeError, "RegExp.prototype.\(name) getter called on a non-object")
    }
    if let slots = regExpSlots(call.this), slots.values[1].isString { return slots }
    if object == currentRealm[.regExpPrototype] { return nil }
    throw makeError(.typeError, "RegExp.prototype.\(name) getter called on a non-RegExp")
  }

  /// get RegExp.prototype.global and the other flags: RegExpHasFlag.
  ///
  /// ECMA-262 section 22.2.6.4.1: <https://tc39.es/ecma262/#sec-regexphasflag>
  static func regExpFlagGetter(_ flag: Character, _ name: String) -> HostFunction {
    { runtime, call throws(JSThrow) in
      guard let slots = try runtime.accessorFlags(call, name), let flags = slots.values[1].string
      else { return .undefined }
      let unit = flag.utf16.first ?? 0
      return .boolean(runtime.heap.codeUnits(of: flags).contains(unit))
    }
  }

  /// get RegExp.prototype.flags: the flags read back through their
  /// accessors, so a subclass's overrides show.
  ///
  /// ECMA-262 section 22.2.6.4: <https://tc39.es/ecma262/#sec-get-regexp.prototype.flags>
  static func regExpFlags(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    guard let object = call.this.object else {
      throw runtime.makeError(.typeError, "RegExp.prototype.flags getter called on a non-object")
    }
    var result = ""
    for (name, flag) in regExpFlagAccessors {
      let value = try runtime.get(object, runtime.heap.propertyKey(name), receiver: call.this)
      if runtime.toBoolean(value) { result.append(flag) }
    }
    return .string(runtime.heap.makeString(result))
  }

  /// get RegExp.prototype.source.
  ///
  /// ECMA-262 section 22.2.6.13: <https://tc39.es/ecma262/#sec-get-regexp.prototype.source>
  static func regExpSource(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let slots = try runtime.accessorFlags(call, "source"),
      let source = slots.values[0].string
    else { return .string(runtime.heap.makeString("(?:)")) }
    return runtime.stringValue(Self.escapeRegExpPattern(runtime.heap.codeUnits(of: source)))
  }

  /// EscapeRegExpPattern ( P, F ): the source as it could be written
  /// between slashes. `/` outside a class and line terminators are escaped;
  /// an empty pattern is `(?:)`.
  ///
  /// ECMA-262 section 22.2.6.13.1: <https://tc39.es/ecma262/#sec-escaperegexppattern>
  static func escapeRegExpPattern(_ units: some Collection<UInt16>) -> [UInt16] {
    if units.isEmpty { return Array("(?:)".utf16) }
    var result: [UInt16] = []
    var inClass = false
    var escaped = false
    for unit in units {
      switch unit {
      case 0x0A: result += Array((escaped ? "n" : "\\n").utf16)
      case 0x0D: result += Array((escaped ? "r" : "\\r").utf16)
      case 0x2028: result += Array((escaped ? "u2028" : "\\u2028").utf16)
      case 0x2029: result += Array((escaped ? "u2029" : "\\u2029").utf16)
      case 0x2F where !escaped && !inClass: result += [0x5C, 0x2F]
      default: result.append(unit)
      }
      if !escaped, unit == 0x5B { inClass = true }
      if !escaped, unit == 0x5D { inClass = false }
      escaped = !escaped && unit == 0x5C
    }
    return result
  }

  /// RegExp.prototype.exec ( string ).
  static func regExpExecMethod(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let object = call.this.object, runtime.isRegExpObject(call.this) else {
      throw runtime.makeError(
        .typeError, "RegExp.prototype.exec called on an incompatible receiver")
    }
    let string = try runtime.toString(runtime.argument(call, 0))
    return try runtime.regExpBuiltinExec(object, string)
  }

  /// RegExp.prototype.test ( S ).
  static func regExpTest(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    guard let object = call.this.object else {
      throw runtime.makeError(.typeError, "RegExp.prototype.test called on a non-object")
    }
    let string = try runtime.toString(runtime.argument(call, 0))
    return .boolean(!(try runtime.regExpExec(object, string)).isNull)
  }

  /// RegExp.prototype.toString ( ).
  static func regExpToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let object = call.this.object else {
      throw runtime.makeError(.typeError, "RegExp.prototype.toString called on a non-object")
    }
    let source = try runtime.stringUnits(
      runtime.get(object, runtime.heap.propertyKey("source"), receiver: call.this))
    let flags = try runtime.stringUnits(
      runtime.get(object, runtime.heap.propertyKey("flags"), receiver: call.this))
    return runtime.stringValue([0x2F] + source + [0x2F] + flags)
  }
}
