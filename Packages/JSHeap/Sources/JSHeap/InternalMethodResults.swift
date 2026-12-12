/// What [[Get]] found. This package never runs user code, so where the
/// specification calls a getter, [[Get]] stops and says which one; the
/// interpreter makes the call.
public enum GetResult: Equatable, Sendable {
  case value(JSValue)
  /// Call `getter` with `receiver` as `this`; its result is the result.
  case callGetter(JSValue, receiver: JSValue)
}

/// What [[Set]] decided. Where the specification calls a setter, [[Set]]
/// stops and says which one; the interpreter calls it with the value, and
/// the result of [[Set]] is then true.
public enum SetResult: Equatable, Sendable {
  case completed(Bool)
  /// Call `setter` with `receiver` as `this` and the value as its argument.
  case callSetter(JSValue, receiver: JSValue)
}

/// An abrupt completion an internal method can produce without running user
/// code.
public enum ObjectOperationError: Error, Equatable, Sendable {
  /// A RangeError: ArraySetLength given a length that is not an integer from
  /// 0 to 2^32 − 1.
  case invalidArrayLength
  /// A TypeError: ToNumber given a Symbol.
  case symbolToNumber
  /// A TypeError: ToNumber given a BigInt.
  case bigIntToNumber
  /// The operation needs ToPrimitive on an object, which runs user code. The
  /// interpreter converts the value first, observably, and calls again.
  case needsPrimitive
  /// A typed array's element was given an object: ToNumber runs user code.
  /// The interpreter converts the value once and calls again with the
  /// Number.
  case needsNumber
}
