import JSHeap
import JSNumerics

/// BigInt objects (ECMA-262 section 21.2).
extension JSRuntime {
  mutating func installBigIntBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.bigIntPrototype] = prototype
    let bigInt = defineConstructor(
      "BigInt", 1, prototype: prototype, context, Self.bigIntConstructor)
    defineMethod(bigInt, "asIntN", 2, context, Self.bigIntAsIntN)
    defineMethod(bigInt, "asUintN", 2, context, Self.bigIntAsUintN)
    defineMethod(prototype, "toLocaleString", 0, context, Self.bigIntToLocaleString)
    defineMethod(prototype, "toString", 0, context, Self.bigIntPrototypeToString)
    defineMethod(prototype, "valueOf", 0, context, Self.bigIntValueOf)
    defineToStringTag(prototype, "BigInt")
  }

  /// BigInt ( value ).
  ///
  /// ECMA-262 section 21.2.1.1: <https://tc39.es/ecma262/#sec-bigint-constructor-number-value>
  static func bigIntConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if !call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "BigInt is not a constructor")
    }
    let primitive = try runtime.toPrimitive(runtime.argument(call, 0), preferring: .number)
    guard let number = primitive.number else {
      return .bigInt(runtime.heap.makeBigInt(try runtime.toBigInt(primitive)))
    }
    guard let value = numberToBigInt(number) else {
      throw runtime.makeError(
        .rangeError, "The number \(numberToString(number)) cannot be converted to a BigInt")
    }
    return .bigInt(runtime.heap.makeBigInt(value))
  }

  /// BigInt.asIntN ( bits, bigint ).
  ///
  /// ECMA-262 section 21.2.2.1: <https://tc39.es/ecma262/#sec-bigint.asintn>
  static func bigIntAsIntN(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let bits = try runtime.toIndex(runtime.argument(call, 0), "bit count")
    let value = try runtime.toBigInt(runtime.argument(call, 1))
    return .bigInt(runtime.heap.makeBigInt(JSNumerics.bigIntAsIntN(bits: bits, value)))
  }

  /// BigInt.asUintN ( bits, bigint ).
  ///
  /// ECMA-262 section 21.2.2.2: <https://tc39.es/ecma262/#sec-bigint.asuintn>
  static func bigIntAsUintN(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let bits = try runtime.toIndex(runtime.argument(call, 0), "bit count")
    let value = try runtime.toBigInt(runtime.argument(call, 1))
    let result = try runtime.withinLimit(bigIntAsUIntN(bits: bits, value))
    return .bigInt(runtime.heap.makeBigInt(result))
  }

  /// BigInt.prototype.toLocaleString ( [ locales [ , options ] ] ), as
  /// ECMA-402 replaces it: through Intl.NumberFormat.
  ///
  /// ECMA-402 section 21.2.1: <https://tc39.es/ecma402/#sup-bigint.prototype.tolocalestring>
  static func bigIntToLocaleString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let value = try runtime.thisBigIntValue(call.this, "BigInt.prototype.toLocaleString")
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let bigInt = runtime.heap.root(.bigInt(runtime.heap.makeBigInt(value)))
    return try runtime.localeString(of: runtime.heap[bigInt], call)
  }

  /// BigInt.prototype.toString ( [ radix ] ).
  ///
  /// ECMA-262 section 21.2.3.3: <https://tc39.es/ecma262/#sec-bigint.prototype.tostring>
  static func bigIntPrototypeToString(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let value = try runtime.thisBigIntValue(call.this, "BigInt.prototype.toString")
    let argument = runtime.argument(call, 0)
    let radix = argument.isUndefined ? 10 : toIntegerOrInfinity(try runtime.toNumber(argument))
    guard radix >= 2, radix <= 36 else {
      throw runtime.makeError(.rangeError, "toString() radix must be between 2 and 36")
    }
    return .string(runtime.heap.makeString(bigIntToString(value, radix: Int(radix))))
  }

  /// BigInt.prototype.valueOf ( ).
  ///
  /// ECMA-262 section 21.2.3.4: <https://tc39.es/ecma262/#sec-bigint.prototype.valueof>
  static func bigIntValueOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let value = try runtime.thisBigIntValue(call.this, "BigInt.prototype.valueOf")
    return .bigInt(runtime.heap.makeBigInt(value))
  }

  /// ThisBigIntValue ( value ).
  ///
  /// ECMA-262 section 21.2.3.4.1: <https://tc39.es/ecma262/#sec-thisbigintvalue>
  mutating func thisBigIntValue(_ value: JSValue, _ method: String) throws(JSThrow) -> BigInteger {
    if let bigInt = value.bigInt ?? slotValue(of: value, .bigIntData)?.bigInt {
      return heap.value(of: bigInt)
    }
    throw makeError(.typeError, "\(method) requires that 'this' be a BigInt")
  }

  /// ToBigInt ( argument ).
  ///
  /// ECMA-262 section 7.1.13: <https://tc39.es/ecma262/#sec-tobigint>
  mutating func toBigInt(_ value: JSValue) throws(JSThrow) -> BigInteger {
    let primitive = try toPrimitive(value, preferring: .number)
    if let bigInt = primitive.bigInt { return heap.value(of: bigInt) }
    if let boolean = primitive.boolean { return BigInteger(boolean ? 1 : 0) }
    if let string = primitive.string {
      guard let value = stringToBigInt(heap.codeUnits(of: string)) else {
        let text = heap.repairedSwiftString(of: string)
        throw makeError(.syntaxError, "Cannot convert \(text) to a BigInt")
      }
      return value
    }
    throw makeError(.typeError, "Cannot convert \(describeForError(primitive)) to a BigInt")
  }
}
