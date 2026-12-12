import JSNumerics

extension JSHeap {
  /// ToNumber ( argument ) for every value but an object, whose conversion
  /// runs user code (ToPrimitive) and so belongs to the interpreter.
  ///
  /// ECMA-262 section 7.1.4: <https://tc39.es/ecma262/#sec-tonumber>
  public func toNumber(_ value: JSValue) throws(ObjectOperationError) -> Double {
    if let number = value.number { return number }
    if value.isUndefined { return .nan }
    if value.isNull { return 0 }
    if let boolean = value.boolean { return boolean ? 1 : 0 }
    if let string = value.string { return stringToNumber(codeUnits(of: string)) }
    if value.isSymbol { throw .symbolToNumber }
    if value.isBigInt { throw .bigIntToNumber }
    throw .needsPrimitive
  }
}
