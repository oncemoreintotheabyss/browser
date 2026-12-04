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
  /// No object has a [[Call]] internal method yet, so no object is
  /// "function" yet; functions will be a kind of object that answers here.
  /// No object has [[IsHTMLDDA]] either (that is `document.all`, a Bindings
  /// concern).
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
    return .object
  }
}
