import JSHeap
import JSRegExp

/// The RegExp constructor and the making of RegExp objects (ECMA-262
/// sections 22.2.3 and 22.2.4), on JSRegExp's matcher.
extension JSRuntime {
  mutating func installRegExpBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.regExpPrototype] = prototype
    let constructor = defineConstructor(
      "RegExp", 2, prototype: prototype, context, Self.regExpConstructor)
    context.realm.intrinsics[.regExpConstructor] = constructor
    defineMethod(constructor, "escape", 1, context, Self.regExpEscape)
    defineGetter(
      constructor, key: .symbol(symbols.species), name: "[Symbol.species]", context,
      Self.returnThis)
    installRegExpPrototype(prototype, context)
    installRegExpSymbolMethods(prototype, &context)
    installLegacyRegExpBuiltins(constructor, prototype, context)
  }

  /// RegExp ( pattern, flags ).
  ///
  /// ECMA-262 section 22.2.4.1: <https://tc39.es/ecma262/#sec-regexp-pattern-flags>
  static func regExpConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let pattern = runtime.argument(call, 0)
    let flags = runtime.argument(call, 1)
    let patternIsRegExp = try runtime.isRegExp(pattern)
    var newTarget = call.newTarget
    if newTarget.isUndefined {
      newTarget = call.callee
      if patternIsRegExp, flags.isUndefined {
        let patternConstructor = try runtime.getValue(pattern, runtime.keys.constructor)
        if newTarget == patternConstructor { return pattern }
      }
    }
    let source: JSValue
    let flagsValue: JSValue
    if let slots = runtime.regExpSlots(pattern) {
      source = slots.values[0]
      flagsValue = flags.isUndefined ? slots.values[1] : flags
    } else if patternIsRegExp {
      source = try runtime.getValue(pattern, runtime.heap.propertyKey("source"))
      flagsValue =
        flags.isUndefined ? try runtime.getValue(pattern, runtime.heap.propertyKey("flags")) : flags
    } else {
      source = pattern
      flagsValue = flags
    }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(source)
    _ = runtime.heap.root(flagsValue)
    let object = try runtime.regExpAlloc(newTarget)
    _ = runtime.heap.root(.object(object))
    try runtime.regExpInitialize(object, source, flagsValue)
    return .object(object)
  }

  /// The internal slots of a RegExp object, or nil for anything else.
  func regExpSlots(_ value: JSValue) -> InternalSlots? {
    guard let object = value.object, let slots = heap.internalSlots(of: object),
      slots.kind == InternalSlotKind.regExp.rawValue
    else { return nil }
    return slots
  }

  /// Whether `value` has [[RegExpMatcher]].
  func isRegExpObject(_ value: JSValue) -> Bool {
    regExpSlots(value) != nil
  }

  /// RegExpAlloc ( newTarget ): an object with RegExp's internal slots,
  /// not yet initialized, and its own `lastIndex`. Annex B's legacy
  /// features are enabled only for the running realm's own %RegExp%.
  ///
  /// ECMA-262 section 22.2.3.2: <https://tc39.es/ecma262/#sec-regexpalloc>
  mutating func regExpAlloc(_ newTarget: JSValue) throws(JSThrow) -> JSObject {
    let prototype = try self.prototype(from: newTarget) { $0[.regExpPrototype] }
    let realm = currentRealmIndex
    let legacyFeaturesEnabled = newTarget == .object(currentRealm[.regExpConstructor])
    let object = makeObject(
      prototype: prototype, slots: .regExp,
      values: [
        .undefined, .undefined, .number(-1), .number(Double(realm)),
        .boolean(legacyFeaturesEnabled),
      ])
    try definePropertyOrThrow(
      object, heap.propertyKey("lastIndex"),
      .data(.undefined, writable: true, enumerable: false, configurable: false))
    return object
  }

  /// RegExpInitialize ( obj, pattern, flags ): parses and compiles, or
  /// throws a SyntaxError, then sets `lastIndex` to 0.
  ///
  /// ECMA-262 section 22.2.3.3: <https://tc39.es/ecma262/#sec-regexpinitialize>
  mutating func regExpInitialize(_ object: JSObject, _ pattern: JSValue, _ flags: JSValue)
    throws(JSThrow)
  {
    let source = pattern.isUndefined ? heap.makeString("") : try toString(pattern)
    _ = heap.root(.string(source))
    let flagsString = flags.isUndefined ? heap.makeString("") : try toString(flags)
    _ = heap.root(.string(flagsString))
    let position: Int
    do {
      let parsedFlags = try JSRegExpFlags(source: heap.codeUnits(of: flagsString))
      position = try regExpMatchers.position(
        source: Array(heap.codeUnits(of: source)), flags: parsedFlags)
    } catch {
      throw makeError(.syntaxError, "Invalid regular expression: \(error.message)")
    }
    heap.withInternalSlots(of: object) {
      $0.values[0] = .string(source)
      $0.values[1] = .string(flagsString)
      $0.values[2] = .number(Double(position))
    }
    try setOrThrow(object, heap.propertyKey("lastIndex"), .number(0))
  }

  /// RegExpCreate ( P, F ): a new RegExp from the running realm's %RegExp%.
  ///
  /// ECMA-262 section 22.2.3.1: <https://tc39.es/ecma262/#sec-regexpcreate>
  mutating func regExpCreate(_ pattern: JSValue, flags: JSValue) throws(JSThrow) -> JSValue {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let object = try regExpAlloc(.object(currentRealm[.regExpConstructor]))
    _ = heap.root(.object(object))
    try regExpInitialize(object, pattern, flags)
    return .object(object)
  }

  /// The matcher of a RegExp object's internal slots.
  func regExpMatcher(_ slots: InternalSlots) -> JSRegExpMatcher {
    regExpMatchers[Int(slots.values[2].number ?? 0)]
  }
}
