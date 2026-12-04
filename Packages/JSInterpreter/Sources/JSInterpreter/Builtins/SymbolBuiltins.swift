import JSHeap

/// Symbol objects (ECMA-262 section 20.4).
extension JSRuntime {
  mutating func installSymbolBuiltins(_ context: inout RealmContext) {
    let prototype = context.realm.symbolPrototype
    let symbol = defineConstructor(
      "Symbol", 0, prototype: prototype, context, Self.symbolConstructor)
    for (name, value) in symbols.all {
      defineConstant(symbol, name, .symbol(value))
    }
    defineMethod(symbol, "for", 1, context, Self.symbolFor)
    defineMethod(symbol, "keyFor", 1, context, Self.symbolKeyFor)
    defineGetter(
      prototype, key: heap.propertyKey("description"), name: "description", context,
      Self.symbolDescription)
    defineMethod(prototype, "toString", 0, context, Self.symbolToString)
    defineMethod(prototype, "valueOf", 0, context, Self.symbolValueOf)
    let toPrimitive = defineMethod(
      prototype, symbol: symbols.toPrimitive, 1, context, Self.symbolValueOf)
    _ = try? heap.defineOwnProperty(
      prototype, .symbol(symbols.toPrimitive),
      .data(.object(toPrimitive), writable: false, enumerable: false, configurable: true))
    defineToStringTag(prototype, "Symbol")
  }

  /// Symbol ( [ description ] ).
  ///
  /// ECMA-262 section 20.4.1.1: <https://tc39.es/ecma262/#sec-symbol-description>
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

  /// Symbol.for ( key ).
  ///
  /// ECMA-262 section 20.4.2.2: <https://tc39.es/ecma262/#sec-symbol.for>
  static func symbolFor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let key = try runtime.toString(runtime.argument(call, 0))
    let units = Array(runtime.heap.codeUnits(of: key))
    if let symbol = runtime.symbolRegistry[units] { return .symbol(symbol) }
    let symbol = runtime.heap.makeSymbol(description: key)
    _ = runtime.heap.makePersistentRoot(.symbol(symbol))
    runtime.symbolRegistry[units] = symbol
    return .symbol(symbol)
  }

  /// Symbol.keyFor ( sym ).
  ///
  /// ECMA-262 section 20.4.2.6: <https://tc39.es/ecma262/#sec-symbol.keyfor>
  static func symbolKeyFor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let symbol = runtime.argument(call, 0).symbol else {
      throw runtime.makeError(.typeError, "Symbol.keyFor requires a symbol")
    }
    guard runtime.isRegistered(symbol), let key = runtime.heap.description(of: symbol) else {
      return .undefined
    }
    return .string(key)
  }

  /// Whether `Symbol.for` made the symbol: KeyForSymbol is not undefined.
  func isRegistered(_ symbol: JSSymbol) -> Bool {
    guard let description = heap.description(of: symbol) else { return false }
    return symbolRegistry[Array(heap.codeUnits(of: description))] == symbol
  }

  /// get Symbol.prototype.description.
  ///
  /// ECMA-262 section 20.4.3.2: <https://tc39.es/ecma262/#sec-symbol.prototype.description>
  static func symbolDescription(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let symbol = try runtime.thisSymbolValue(call.this, "Symbol.prototype.description")
    return runtime.heap.description(of: symbol).map(JSValue.string) ?? .undefined
  }

  /// Symbol.prototype.toString ( ).
  ///
  /// ECMA-262 section 20.4.3.3: <https://tc39.es/ecma262/#sec-symbol.prototype.tostring>
  static func symbolToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let symbol = try runtime.thisSymbolValue(call.this, "Symbol.prototype.toString")
    return .string(runtime.symbolDescriptiveString(symbol))
  }

  /// Symbol.prototype.valueOf ( ), which is also
  /// Symbol.prototype [ @@toPrimitive ] ( hint ).
  ///
  /// ECMA-262 section 20.4.3.4: <https://tc39.es/ecma262/#sec-symbol.prototype.valueof>
  static func symbolValueOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .symbol(try runtime.thisSymbolValue(call.this, "Symbol.prototype.valueOf"))
  }

  /// ThisSymbolValue ( value ).
  ///
  /// ECMA-262 section 20.4.3.4.1: <https://tc39.es/ecma262/#sec-thissymbolvalue>
  mutating func thisSymbolValue(_ value: JSValue, _ method: String) throws(JSThrow) -> JSSymbol {
    if let symbol = value.symbol ?? slotValue(of: value, .symbolData)?.symbol { return symbol }
    throw makeError(.typeError, "\(method) requires that 'this' be a Symbol")
  }

  /// SymbolDescriptiveString ( sym ).
  ///
  /// ECMA-262 section 20.4.3.3.1: <https://tc39.es/ecma262/#sec-symboldescriptivestring>
  mutating func symbolDescriptiveString(_ symbol: JSSymbol) -> JSString {
    let description = heap.description(of: symbol).map { heap.codeUnits(of: $0) } ?? []
    return heap.makeString(Array("Symbol(".utf16) + description + Array(")".utf16))
  }
}
