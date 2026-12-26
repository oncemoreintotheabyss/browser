/// How an ECMAScript function object behaves when called.
public struct FunctionFlags: OptionSet, Hashable, Sendable {
  public let rawValue: UInt8

  public init(rawValue: UInt8) {
    self.rawValue = rawValue
  }

  /// It has [[Construct]].
  public static let constructor = Self(rawValue: 1 << 0)
  /// [[Strict]] is true.
  public static let strict = Self(rawValue: 1 << 1)
  /// [[ThisMode]] is lexical: an arrow function.
  public static let lexicalThis = Self(rawValue: 1 << 2)
  /// [[IsClassConstructor]] is true: [[Call]] throws a TypeError.
  public static let classConstructor = Self(rawValue: 1 << 3)
  /// [[ConstructorKind]] is derived.
  public static let derived = Self(rawValue: 1 << 4)
}

/// The internal slots of an ECMAScript function object that the interpreter
/// needs to call it (ECMA-262 table 30). The heap gives `code` and `realm` no
/// meaning; the interpreter does.
///
/// ECMA-262 section 10.2: <https://tc39.es/ecma262/#sec-ecmascript-function-objects>
public struct FunctionSlots: Hashable, Sendable {
  /// [[ECMAScriptCode]], as the interpreter's index of the compiled code.
  public var code: UInt32
  /// [[Realm]], as the interpreter's index of the realm.
  public var realm: UInt32
  /// [[Environment]]: an environment made by `makeEnvironment`, or
  /// undefined when the function captures nothing.
  public var environment: JSValue
  /// [[HomeObject]], or undefined.
  public var homeObject: JSValue
  /// For an arrow function, the `this` and `new.target` of the code it was
  /// made in, which the specification finds in its [[Environment]].
  public var lexicalThis: JSValue
  public var lexicalNewTarget: JSValue
  public var flags: FunctionFlags

  public init(
    code: UInt32,
    realm: UInt32,
    environment: JSValue = .undefined,
    homeObject: JSValue = .undefined,
    lexicalThis: JSValue = .undefined,
    lexicalNewTarget: JSValue = .undefined,
    flags: FunctionFlags
  ) {
    self.code = code
    self.realm = realm
    self.environment = environment
    self.homeObject = homeObject
    self.lexicalThis = lexicalThis
    self.lexicalNewTarget = lexicalNewTarget
    self.flags = flags
  }
}

/// The internal slots of a bound function exotic object (ECMA-262 table 31).
///
/// ECMA-262 section 10.4.1: <https://tc39.es/ecma262/#sec-bound-function-exotic-objects>
public struct BoundFunctionSlots: Hashable, Sendable {
  /// [[BoundTargetFunction]].
  public var target: JSObject
  /// [[BoundThis]].
  public var boundThis: JSValue
  /// [[BoundArguments]].
  public var boundArguments: [JSValue]

  public init(target: JSObject, boundThis: JSValue, boundArguments: [JSValue]) {
    self.target = target
    self.boundThis = boundThis
    self.boundArguments = boundArguments
  }
}

/// The internal slots of a built-in function the embedder implements in
/// Swift. `function` names it in the embedder's own table; `data` is a value
/// it may keep alive with the function (a target, a promise, a counter).
///
/// ECMA-262 section 10.3: <https://tc39.es/ecma262/#sec-built-in-function-objects>
public struct HostFunctionSlots: Hashable, Sendable {
  public var function: UInt32
  /// [[Realm]], as the embedder's index of the realm.
  public var realm: UInt32
  public var isConstructor: Bool
  public var data: JSValue

  public init(function: UInt32, realm: UInt32, isConstructor: Bool, data: JSValue = .undefined) {
    self.function = function
    self.realm = realm
    self.isConstructor = isConstructor
    self.data = data
  }
}

/// What [[Call]] and [[Construct]] would run. This package never runs code,
/// so it says what is there and the interpreter runs it.
public enum CallableSlots: Hashable, Sendable {
  case function(FunctionSlots)
  case bound(BoundFunctionSlots)
  case host(HostFunctionSlots)

  /// Appends every value the slots keep alive, without building an array of
  /// them first.
  func appendReferencedValues(to values: inout [JSValue]) {
    switch self {
    case .function(let slots):
      values.append(slots.environment)
      values.append(slots.homeObject)
      values.append(slots.lexicalThis)
      values.append(slots.lexicalNewTarget)
    case .bound(let slots):
      values.append(.object(slots.target))
      values.append(slots.boundThis)
      values.append(contentsOf: slots.boundArguments)
    case .host(let slots): values.append(slots.data)
    }
  }
}
