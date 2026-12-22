import JSHeap
import JSNumerics

/// The String constructor and its properties (ECMA-262 sections 22.1.1 and
/// 22.1.2).
extension JSRuntime {
  mutating func installStringBuiltins(_ context: inout RealmContext) {
    let prototype = context.realm.stringPrototype
    heap.setInternalSlots(
      InternalSlots(
        kind: InternalSlotKind.stringData.rawValue, values: [.string(heap.makeString(""))]),
      of: prototype)
    _ = try? heap.defineOwnProperty(
      prototype, keys.length,
      .data(.number(0), writable: false, enumerable: false, configurable: false))
    let string = defineConstructor(
      "String", 1, prototype: prototype, context, Self.stringConstructor)
    defineMethod(string, "fromCharCode", 1, context, Self.stringFromCharCode)
    defineMethod(string, "fromCodePoint", 1, context, Self.stringFromCodePoint)
    defineMethod(string, "raw", 1, context, Self.stringRaw)
    installStringPrototype(prototype, context)
    installStringSearch(prototype, context)
    installStringTransforms(prototype, context)
    installStringPatternMethods(prototype, context)
    installStringHTMLMethods(prototype, context)
    defineMethod(prototype, "substr", 2, context, Self.stringSubstr)
    installStringIterator(&context)
  }

  /// String ( value ).
  ///
  /// ECMA-262 section 22.1.1.1: <https://tc39.es/ecma262/#sec-string-constructor-string-value>
  static func stringConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let string: JSString
    if call.argumentCount == 0 {
      string = runtime.heap.makeString("")
    } else if let symbol = runtime.argument(call, 0).symbol, call.newTarget.isUndefined {
      return .string(runtime.symbolDescriptiveString(symbol))
    } else {
      string = try runtime.toString(runtime.argument(call, 0))
    }
    if call.newTarget.isUndefined { return .string(string) }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.string(string))
    let prototype = try runtime.prototype(from: call.newTarget) { $0.stringPrototype }
    return .object(runtime.makeStringObject(string, prototype: prototype))
  }

  /// String.fromCharCode ( ...codeUnits ).
  ///
  /// ECMA-262 section 22.1.2.1: <https://tc39.es/ecma262/#sec-string.fromcharcode>
  static func stringFromCharCode(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    var units: [UInt16] = []
    for argument in runtime.arguments(call) {
      units.append(toUInt16(try runtime.toNumber(argument)))
    }
    return .string(runtime.heap.makeString(units))
  }

  /// String.fromCodePoint ( ...codePoints ).
  ///
  /// ECMA-262 section 22.1.2.2: <https://tc39.es/ecma262/#sec-string.fromcodepoint>
  static func stringFromCodePoint(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    var units: [UInt16] = []
    for argument in runtime.arguments(call) {
      let number = try runtime.toNumber(argument)
      guard isIntegral(number), (0...0x10FFFF).contains(number) else {
        throw runtime.makeError(.rangeError, "Invalid code point \(numberToString(number))")
      }
      units.append(contentsOf: Self.utf16(codePoint: UInt32(number)))
    }
    return .string(runtime.heap.makeString(units))
  }

  /// UTF16EncodeCodePoint ( cp ).
  static func utf16(codePoint: UInt32) -> [UInt16] {
    guard codePoint > 0xFFFF else { return [UInt16(codePoint)] }
    let offset = codePoint - 0x10000
    return [UInt16(0xD800 + (offset >> 10)), UInt16(0xDC00 + (offset & 0x3FF))]
  }

  /// String.raw ( template, ...substitutions ).
  ///
  /// ECMA-262 section 22.1.2.4: <https://tc39.es/ecma262/#sec-string.raw>
  static func stringRaw(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let cooked = try runtime.toObject(runtime.argument(call, 0))
    let rawValue = try runtime.get(
      cooked, runtime.heap.propertyKey("raw"), receiver: .object(cooked))
    let raw = try runtime.toObject(rawValue)
    let literalCount = try runtime.lengthOfArrayLike(raw)
    var units: [UInt16] = []
    for index in 0..<literalCount {
      try runtime.countStep()
      let segment = try runtime.get(raw, runtime.indexKey(index), receiver: .object(raw))
      units += runtime.heap.codeUnits(of: try runtime.toString(segment))
      guard index + 1 < literalCount, index + 1 < call.argumentCount else { continue }
      units += runtime.heap.codeUnits(of: try runtime.toString(runtime.argument(call, index + 1)))
    }
    return .string(runtime.heap.makeString(units))
  }

  /// RequireObjectCoercible on `this`, then ToString: how most
  /// String.prototype methods start.
  mutating func thisStringUnits(_ call: HostCall, _ method: String) throws(JSThrow) -> [UInt16] {
    if call.this.isNullish {
      throw makeError(.typeError, "\(method) called on null or undefined")
    }
    return Array(heap.codeUnits(of: try toString(call.this)))
  }

  /// ToString of an argument, as code units.
  mutating func stringUnits(_ value: JSValue) throws(JSThrow) -> [UInt16] {
    Array(heap.codeUnits(of: try toString(value)))
  }

  /// A new string value from code units.
  mutating func stringValue(_ units: some Collection<UInt16>) -> JSValue {
    .string(heap.makeString(Array(units)))
  }
}
