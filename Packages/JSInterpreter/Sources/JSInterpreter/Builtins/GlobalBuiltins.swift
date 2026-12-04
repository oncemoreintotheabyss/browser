import JSHeap

/// The global object's own properties that are not installed elsewhere:
/// the value properties, `String`, `Number`, `Boolean`, `Symbol`, and the
/// host's `print`.
extension JSRuntime {
  mutating func installGlobalBuiltins(_ context: inout RealmContext) {
    let realm = context.realm
    let global = realm.globalObject
    defineBuiltinProperty(global, heap.propertyKey("globalThis"), .object(global))
    defineConstant(global, "NaN", .number(.nan))
    defineConstant(global, "Infinity", .number(.infinity))
    defineConstant(global, "undefined", .undefined)
    defineMethod(global, "print", 1, context, Self.print)
    defineConstructor(
      "String", 1, prototype: realm.stringPrototype, context, Self.stringConstructor)
    defineConstructor(
      "Number", 1, prototype: realm.numberPrototype, context, Self.numberConstructor)
    defineConstructor(
      "Boolean", 1, prototype: realm.booleanPrototype, context, Self.booleanConstructor)
    let symbol = defineConstructor(
      "Symbol", 0, prototype: realm.symbolPrototype, context, Self.symbolConstructor)
    for (name, value) in [
      ("hasInstance", symbols.hasInstance), ("iterator", symbols.iterator),
      ("toPrimitive", symbols.toPrimitive), ("toStringTag", symbols.toStringTag),
    ] {
      defineConstant(symbol, name, .symbol(value))
    }
    defineMethod(realm.symbolPrototype, "toString", 0, context, Self.symbolToString)
  }

  /// `print(...values)`: the host's way out, one line per call.
  static func print(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    var pieces: [String] = []
    for value in runtime.arguments(call) {
      pieces.append(runtime.heap.repairedSwiftString(of: try runtime.toString(value)))
    }
    runtime.output(pieces.joined(separator: " "))
    return .undefined
  }

  /// String ( value ), as a function; `new String` waits for String
  /// objects.
  static func stringConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if call.argumentCount == 0 { return .string(runtime.heap.makeString("")) }
    let value = runtime.argument(call, 0)
    if let symbol = value.symbol, call.newTarget.isUndefined {
      return .string(runtime.symbolDescriptiveString(symbol))
    }
    return .string(try runtime.toString(value))
  }

  static func numberConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    call.argumentCount == 0 ? .number(0) : .number(try runtime.toNumber(runtime.argument(call, 0)))
  }

  static func booleanConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .boolean(runtime.toBoolean(runtime.argument(call, 0)))
  }

  static func symbolConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if !call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Symbol is not a constructor")
    }
    let description = runtime.argument(call, 0)
    let text = description.isUndefined ? nil : try runtime.toString(description)
    return .symbol(runtime.heap.makeSymbol(description: text))
  }

  static func symbolToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let value = call.this.symbol else {
      throw runtime.makeError(.typeError, "Symbol.prototype.toString requires a symbol")
    }
    return .string(runtime.symbolDescriptiveString(value))
  }

  /// SymbolDescriptiveString ( sym ).
  mutating func symbolDescriptiveString(_ symbol: JSSymbol) -> JSString {
    let description = heap.description(of: symbol).map { heap.codeUnits(of: $0) } ?? []
    return heap.makeString(Array("Symbol(".utf16) + description + Array(")".utf16))
  }
}
