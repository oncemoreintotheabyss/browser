import JSHeap
import JSRegExp

/// Where each of %RegExp%'s legacy static properties is in its internal
/// slots of kind `regExpLegacyStatics`.
enum LegacyRegExpStatic: Int, CaseIterable {
  case input
  case lastMatch
  case lastParen
  case leftContext
  case rightContext
  case paren1
  case paren2
  case paren3
  case paren4
  case paren5
  case paren6
  case paren7
  case paren8
  case paren9
}

/// Annex B's legacy RegExp features: %RegExp%'s static properties
/// (`RegExp.$1` and the rest) and RegExp.prototype.compile, as the legacy
/// RegExp features proposal specifies them.
///
/// Proposal: <https://github.com/tc39/proposal-regexp-legacy-features>
extension JSRuntime {
  /// The accessors on %RegExp%, each name with the slot it reads. Only
  /// `input` and its alias `$_` have a setter.
  static let legacyRegExpAccessors: [(String, LegacyRegExpStatic)] = [
    ("input", .input), ("$_", .input),
    ("lastMatch", .lastMatch), ("$&", .lastMatch),
    ("lastParen", .lastParen), ("$+", .lastParen),
    ("leftContext", .leftContext), ("$`", .leftContext),
    ("rightContext", .rightContext), ("$'", .rightContext),
    ("$1", .paren1), ("$2", .paren2), ("$3", .paren3),
    ("$4", .paren4), ("$5", .paren5), ("$6", .paren6),
    ("$7", .paren7), ("$8", .paren8), ("$9", .paren9),
  ]

  mutating func installLegacyRegExpBuiltins(
    _ constructor: JSObject, _ prototype: JSObject, _ context: RealmContext
  ) {
    let empty = JSValue.string(heap.makeString(""))
    let values = [JSValue](repeating: empty, count: LegacyRegExpStatic.allCases.count)
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.regExpLegacyStatics.rawValue, values: values),
      of: constructor)
    for (name, slot) in Self.legacyRegExpAccessors {
      let getter = makeBuiltin(
        "get \(name)", length: 0, realm: context.index, prototype: context.realm.functionPrototype,
        Self.legacyRegExpGetter(slot))
      var setter = JSValue.undefined
      if slot == .input {
        setter = .object(
          makeBuiltin(
            "set \(name)", length: 1, realm: context.index,
            prototype: context.realm.functionPrototype, Self.legacyRegExpSetter(slot)))
      }
      _ = try? heap.defineOwnProperty(
        constructor, heap.propertyKey(name),
        PropertyDescriptor(
          getter: .object(getter), setter: setter, enumerable: false, configurable: true))
    }
    defineMethod(prototype, "compile", 2, context, Self.regExpCompile)
  }

  /// GetLegacyRegExpStaticProperty ( C, thisValue, internalSlotName ).
  static func legacyRegExpGetter(_ slot: LegacyRegExpStatic) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let constructor = runtime.currentRealm[.regExpConstructor]
      guard call.this == .object(constructor) else {
        throw runtime.makeError(.typeError, "RegExp's legacy properties are only on RegExp")
      }
      let value = runtime.heap.internalSlots(of: constructor)?.values[slot.rawValue] ?? .empty
      if value.isEmpty {
        throw runtime.makeError(.typeError, "RegExp's legacy properties were invalidated")
      }
      return value
    }
  }

  /// SetLegacyRegExpStaticProperty ( C, thisValue, internalSlotName, val ).
  static func legacyRegExpSetter(_ slot: LegacyRegExpStatic) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let constructor = runtime.currentRealm[.regExpConstructor]
      guard call.this == .object(constructor) else {
        throw runtime.makeError(.typeError, "RegExp's legacy properties are only on RegExp")
      }
      let string = JSValue.string(try runtime.toString(runtime.argument(call, 0)))
      runtime.heap.withInternalSlots(of: constructor) { $0.values[slot.rawValue] = string }
      return .undefined
    }
  }

  /// The last step of RegExpBuiltinExec after a match: update the running
  /// realm's legacy static properties for a RegExp of that realm with
  /// legacy features, invalidate them for one without, and leave them for
  /// a RegExp of another realm.
  mutating func noteLegacyMatch(
    _ regExp: JSObject, _ match: JSRegExpMatch, _ input: [UInt16], _ string: JSString
  ) {
    guard let slots = regExpSlots(.object(regExp)),
      Int(slots.values[3].number ?? -1) == currentRealmIndex
    else { return }
    let constructor = currentRealm[.regExpConstructor]
    guard slots.values[4] == .true else {
      heap.withInternalSlots(of: constructor) {
        $0.values = [JSValue](repeating: .empty, count: LegacyRegExpStatic.allCases.count)
      }
      return
    }
    let captures = Array(match.captures.dropFirst())
    setLegacyStatic(.input, .string(string))
    setLegacyStatic(.lastMatch, stringValue(input[match.range]))
    setLegacyStatic(.lastParen, legacyCapture(captures.last ?? nil, input))
    setLegacyStatic(.leftContext, stringValue(input[..<match.range.lowerBound]))
    setLegacyStatic(.rightContext, stringValue(input[match.range.upperBound...]))
    for index in 0..<9 {
      let capture = index < captures.count ? captures[index] : nil
      let slot = LegacyRegExpStatic(rawValue: LegacyRegExpStatic.paren1.rawValue + index)!
      setLegacyStatic(slot, legacyCapture(capture, input))
    }
  }

  /// A capture as the legacy properties hold it: the empty string when it
  /// did not participate.
  private mutating func legacyCapture(_ range: Range<Int>?, _ input: [UInt16]) -> JSValue {
    guard let range else { return .string(heap.makeString("")) }
    return stringValue(input[range])
  }

  /// Stores one legacy static property in the running realm's %RegExp%,
  /// where it is reachable before the next allocation.
  private mutating func setLegacyStatic(_ slot: LegacyRegExpStatic, _ value: JSValue) {
    heap.withInternalSlots(of: currentRealm[.regExpConstructor]) {
      $0.values[slot.rawValue] = value
    }
  }

  /// RegExp.prototype.compile ( pattern, flags ).
  static func regExpCompile(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let object = call.this.object, let slots = runtime.regExpSlots(call.this) else {
      throw runtime.makeError(.typeError, "RegExp.prototype.compile called on a non-RegExp")
    }
    guard Int(slots.values[3].number ?? -1) == runtime.currentRealmIndex else {
      throw runtime.makeError(.typeError, "RegExp.prototype.compile called across realms")
    }
    guard slots.values[4] == .true else {
      throw runtime.makeError(.typeError, "RegExp.prototype.compile called on a subclass")
    }
    var pattern = runtime.argument(call, 0)
    var flags = runtime.argument(call, 1)
    if let patternSlots = runtime.regExpSlots(pattern) {
      if !flags.isUndefined {
        throw runtime.makeError(.typeError, "RegExp.prototype.compile: flags with a RegExp")
      }
      pattern = patternSlots.values[0]
      flags = patternSlots.values[1]
    }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(pattern)
    _ = runtime.heap.root(flags)
    try runtime.regExpInitialize(object, pattern, flags)
    return .object(object)
  }
}
