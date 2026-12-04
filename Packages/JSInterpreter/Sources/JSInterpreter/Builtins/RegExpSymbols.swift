import JSHeap
import JSNumerics

/// RegExp.prototype's @@match, @@matchAll, and @@search, and
/// %RegExpStringIteratorPrototype% (ECMA-262 sections 22.2.6 and 22.2.9).
extension JSRuntime {
  mutating func installRegExpSymbolMethods(_ prototype: JSObject, _ context: inout RealmContext) {
    defineMethod(prototype, symbol: symbols.match, 1, context, Self.regExpMatch)
    defineMethod(prototype, symbol: symbols.matchAll, 1, context, Self.regExpMatchAll)
    defineMethod(prototype, symbol: symbols.replace, 2, context, Self.regExpReplace)
    defineMethod(prototype, symbol: symbols.search, 1, context, Self.regExpSearch)
    defineMethod(prototype, symbol: symbols.split, 2, context, Self.regExpSplit)
    let iterator = heap.makeObject(prototype: context.realm.iteratorPrototype)
    _ = heap.makePersistentRoot(.object(iterator))
    context.realm.intrinsics[.regExpStringIteratorPrototype] = iterator
    defineMethod(iterator, "next", 0, context, Self.regExpStringIteratorNext)
    defineToStringTag(iterator, "RegExp String Iterator")
  }

  /// `this` as an object and the string argument, for the symbol methods.
  mutating func regExpAndString(_ call: HostCall, _ method: String) throws(JSThrow)
    -> (JSObject, JSString)
  {
    guard let regExp = call.this.object else {
      throw makeError(.typeError, "RegExp.prototype[\(method)] called on a non-object")
    }
    let string = try toString(argument(call, 0))
    _ = heap.root(.string(string))
    return (regExp, string)
  }

  /// ToString ( Get ( rx, "flags" ) ) as code units.
  mutating func regExpFlagUnits(_ regExp: JSObject) throws(JSThrow) -> [UInt16] {
    try stringUnits(get(regExp, heap.propertyKey("flags"), receiver: .object(regExp)))
  }

  /// RegExp.prototype [ @@match ] ( string ).
  ///
  /// ECMA-262 section 22.2.6.8: <https://tc39.es/ecma262/#sec-regexp.prototype-@@match>
  static func regExpMatch(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (regExp, string) = try runtime.regExpAndString(call, "Symbol.match")
    let flags = try runtime.regExpFlagUnits(regExp)
    guard flags.contains(0x67) else { return try runtime.regExpExec(regExp, string) }
    let unicode = flags.contains(0x75) || flags.contains(0x76)
    try runtime.setOrThrow(regExp, runtime.heap.propertyKey("lastIndex"), .number(0))
    let array = try runtime.arrayCreate(0)
    _ = runtime.heap.root(.object(array))
    var count = 0
    while true {
      try runtime.countStep()
      let result = try runtime.regExpExec(regExp, string)
      guard let object = result.object else { return count == 0 ? .null : .object(array) }
      let matched = try runtime.toString(runtime.get(object, .index(0), receiver: result))
      try runtime.createDataPropertyOrThrow(array, runtime.indexKey(count), .string(matched))
      if runtime.heap.length(of: matched) == 0 {
        try runtime.advanceLastIndexPastEmptyMatch(regExp, string, unicode: unicode)
      }
      count += 1
    }
  }

  /// RegExp.prototype [ @@search ] ( string ).
  ///
  /// ECMA-262 section 22.2.6.12: <https://tc39.es/ecma262/#sec-regexp.prototype-@@search>
  static func regExpSearch(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (regExp, string) = try runtime.regExpAndString(call, "Symbol.search")
    let key = runtime.heap.propertyKey("lastIndex")
    let previous = try runtime.get(regExp, key, receiver: .object(regExp))
    _ = runtime.heap.root(previous)
    if !runtime.heap.sameValue(previous, .number(0)) {
      try runtime.setOrThrow(regExp, key, .number(0))
    }
    let result = try runtime.regExpExec(regExp, string)
    _ = runtime.heap.root(result)
    let current = try runtime.get(regExp, key, receiver: .object(regExp))
    if !runtime.heap.sameValue(current, previous) {
      try runtime.setOrThrow(regExp, key, previous)
    }
    guard let object = result.object else { return .number(-1) }
    return try runtime.get(object, runtime.heap.propertyKey("index"), receiver: result)
  }

  /// SpeciesConstructor ( O, defaultConstructor ).
  ///
  /// ECMA-262 section 7.3.22: <https://tc39.es/ecma262/#sec-speciesconstructor>
  mutating func speciesConstructor(_ object: JSObject, default fallback: JSObject) throws(JSThrow)
    -> JSValue
  {
    let constructor = try get(object, keys.constructor, receiver: .object(object))
    if constructor.isUndefined { return .object(fallback) }
    guard let constructorObject = constructor.object else {
      throw makeError(.typeError, "The constructor property is not an object")
    }
    let species = try get(constructorObject, .symbol(symbols.species), receiver: constructor)
    if species.isNullish { return .object(fallback) }
    guard heap.isConstructor(species) else {
      throw makeError(.typeError, "The species is not a constructor")
    }
    return species
  }

  /// RegExp.prototype [ @@matchAll ] ( string ).
  ///
  /// ECMA-262 section 22.2.6.9: <https://tc39.es/ecma262/#sec-regexp-prototype-matchall>
  static func regExpMatchAll(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (regExp, string) = try runtime.regExpAndString(call, "Symbol.matchAll")
    let constructor = try runtime.speciesConstructor(
      regExp, default: runtime.currentRealm[.regExpConstructor])
    let flags = try runtime.regExpFlagUnits(regExp)
    let flagsValue = runtime.stringValue(flags)
    _ = runtime.heap.root(flagsValue)
    let matcher = try runtime.constructFunction(
      constructor, arguments: [.object(regExp), flagsValue])
    _ = runtime.heap.root(matcher)
    guard let matcherObject = matcher.object else {
      throw runtime.makeError(.typeError, "The species constructor did not return an object")
    }
    let key = runtime.heap.propertyKey("lastIndex")
    let lastIndex = toLength(try runtime.toNumber(runtime.get(regExp, key, receiver: call.this)))
    try runtime.setOrThrow(matcherObject, key, .number(Double(lastIndex)))
    let iterator = runtime.makeObject(
      prototype: runtime.currentRealm[.regExpStringIteratorPrototype], slots: .regExpStringIterator,
      values: [
        matcher, .string(string), .boolean(flags.contains(0x67)),
        .boolean(flags.contains(0x75) || flags.contains(0x76)), .false,
      ])
    return .object(iterator)
  }

  /// %RegExpStringIteratorPrototype%.next ( ).
  ///
  /// ECMA-262 section 22.2.9.2.1: <https://tc39.es/ecma262/#sec-%regexpstringiteratorprototype%.next>
  static func regExpStringIteratorNext(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let iterator = call.this.object, runtime.hasSlots(call.this, .regExpStringIterator),
      let slots = runtime.heap.internalSlots(of: iterator)
    else {
      throw runtime.makeError(
        .typeError, "RegExp String Iterator next called on an incompatible receiver")
    }
    guard slots.values[4] == .false, let regExp = slots.values[0].object,
      let string = slots.values[1].string
    else { return .object(runtime.iteratorResult(.undefined, done: true)) }
    let result = try runtime.regExpExec(regExp, string)
    guard let match = result.object else {
      runtime.heap.withInternalSlots(of: iterator) { $0.values[4] = .true }
      return .object(runtime.iteratorResult(.undefined, done: true))
    }
    if slots.values[2] == .false {
      runtime.heap.withInternalSlots(of: iterator) { $0.values[4] = .true }
      return .object(runtime.iteratorResult(result, done: false))
    }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(result)
    let matched = try runtime.toString(runtime.get(match, .index(0), receiver: result))
    if runtime.heap.length(of: matched) == 0 {
      try runtime.advanceLastIndexPastEmptyMatch(regExp, string, unicode: slots.values[3] == .true)
    }
    return .object(runtime.iteratorResult(result, done: false))
  }
}
