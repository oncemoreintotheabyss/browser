/// The result of the `typeof` operator.
public enum TypeOfResult: String, Sendable {
  case bigint
  case boolean
  case function
  case number
  case object
  case string
  case symbol
  case undefined
}

extension JSHeap {
  /// The `typeof` operator applied to a value, steps 2 to 13.
  ///
  /// An object is "function" if it has [[Call]]: a function object of any
  /// kind. An object with [[IsHTMLDDA]] is "undefined" (B.3.6.3).
  ///
  /// ECMA-262 section 13.5.3.1: <https://tc39.es/ecma262/#sec-typeof-operator-runtime-semantics-evaluation>
  public func typeOf(_ value: JSValue) -> TypeOfResult {
    if value.isNumber { return .number }
    if value.isUndefined { return .undefined }
    if value.isNull { return .object }
    if value.isString { return .string }
    if value.isSymbol { return .symbol }
    if value.isBoolean { return .boolean }
    if value.has(.bigInt) { return .bigint }
    if isHTMLDDA(value) { return .undefined }
    return isCallable(value) ? .function : .object
  }

  /// Whether the value is an object with an [[IsHTMLDDA]] internal slot
  /// (B.3.6), which ToBoolean, IsLooselyEqual, and `typeof` treat as
  /// undefined.
  ///
  /// ECMA-262 section B.3.6: <https://tc39.es/ecma262/#sec-IsHTMLDDA-internal-slot>
  public func isHTMLDDA(_ value: JSValue) -> Bool {
    guard let object = value.object else { return false }
    return objects[object.index].isHTMLDDA
  }

  /// Gives the object an [[IsHTMLDDA]] internal slot. Only a host makes
  /// such an object: `document.all`, or test262's `$262.IsHTMLDDA`.
  public mutating func markHTMLDDA(_ object: JSObject) {
    objects[object.index].isHTMLDDA = true
  }
}
