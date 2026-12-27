import JSHeap
import JSNumerics
import JSParser

/// %Function.prototype%'s methods, the Function constructor, and
/// %ThrowTypeError% (ECMA-262 section 20.2).
extension JSRuntime {
  mutating func installFunctionBuiltins(_ context: inout RealmContext) {
    let prototype = context.realm.functionPrototype
    defineMethod(prototype, "call", 1, context, Self.functionCall)
    defineMethod(prototype, "apply", 2, context, Self.functionApply)
    defineMethod(prototype, "bind", 1, context, Self.functionBind)
    defineMethod(prototype, "toString", 0, context, Self.functionToString)
    let hasInstance = defineMethod(
      prototype, symbol: symbols.hasInstance, 1, context, Self.functionHasInstance)
    _ = try? heap.defineOwnProperty(
      prototype, .symbol(symbols.hasInstance),
      .data(.object(hasInstance), writable: false, enumerable: false, configurable: false))
    let thrower = makeBuiltin(
      "", length: 0, realm: context.index, prototype: prototype, Self.throwTypeError)
    _ = try? heap.defineOwnProperty(
      thrower, keys.length, PropertyDescriptor(configurable: false))
    _ = try? heap.defineOwnProperty(thrower, keys.name, PropertyDescriptor(configurable: false))
    _ = heap.preventExtensions(thrower)
    _ = heap.makePersistentRoot(.object(thrower))
    context.realm.throwTypeError = thrower
    // AddRestrictedFunctionProperties ( F, realm ) (10.2.4).
    for name in ["caller", "arguments"] {
      _ = try? heap.defineOwnProperty(
        prototype, heap.propertyKey(name),
        PropertyDescriptor(
          getter: .object(thrower), setter: .object(thrower), enumerable: false,
          configurable: true))
    }
    context.realm.intrinsics[.functionConstructor] = defineConstructor(
      "Function", 1, prototype: prototype, context, Self.functionConstructor)
  }

  /// Function.prototype [ @@hasInstance ] ( V ).
  ///
  /// ECMA-262 section 20.2.3.6: <https://tc39.es/ecma262/#sec-function.prototype-@@hasinstance>
  static func functionHasInstance(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .boolean(try runtime.ordinaryHasInstance(call.this, runtime.argument(call, 0)))
  }

  /// Function.prototype.call ( thisArg, ...args ).
  static func functionCall(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let arguments = runtime.arguments(call)
    return try runtime.callFunction(
      call.this, this: arguments.first ?? .undefined, arguments: Array(arguments.dropFirst()))
  }

  /// Function.prototype.apply ( thisArg, argArray ).
  static func functionApply(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let list = try runtime.listFromArrayLike(runtime.argument(call, 1))
    return try runtime.callFunction(call.this, this: runtime.argument(call, 0), arguments: list)
  }

  /// Function.prototype.toString ( ): a script's function's
  /// [[SourceText]], or else the NativeFunction form, which names a
  /// built-in with its [[InitialName]].
  ///
  /// ECMA-262 section 20.2.3.5: <https://tc39.es/ecma262/#sec-function.prototype.tostring>
  static func functionToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard runtime.heap.isCallable(call.this) else {
      throw runtime.makeError(.typeError, "Function.prototype.toString requires a function")
    }
    var name = ""
    switch runtime.heap.callableSlots(of: call.this) {
    case .function(let slots):
      if let sourceText = runtime.codes[Int(slots.code)].block.sourceText {
        return .string(runtime.heap.makeString(sourceText.codeUnits))
      }
    case .host(let host): name = nativeFunctionName(runtime.hostFunctionNames[Int(host.function)])
    default: break
    }
    return .string(runtime.heap.makeString("function \(name)() { [native code] }"))
  }

  /// The [[InitialName]] as NativeFunction's `NativeFunctionAccessor?
  /// PropertyName`, or empty when it is not one: RegExp's legacy `$&` has
  /// no such form.
  private static func nativeFunctionName(_ initialName: String) -> String {
    var propertyName = Substring(initialName)
    if propertyName.hasPrefix("get ") || propertyName.hasPrefix("set ") {
      propertyName = propertyName.dropFirst(4)
    }
    guard !propertyName.isEmpty,
      (try? JSParser(source: "({ \(propertyName)() {} })", sourceType: .script).parse()) != nil
    else { return "" }
    return initialName
  }

  /// %ThrowTypeError%.
  static func throwTypeError(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    throw runtime.makeError(.typeError, "'caller', 'callee', and 'arguments' may not be accessed")
  }

  /// Function.prototype.bind ( thisArg, ...args ).
  ///
  /// ECMA-262 section 20.2.3.2: <https://tc39.es/ecma262/#sec-function.prototype.bind>
  static func functionBind(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    guard let target = call.this.object, runtime.heap.isCallable(call.this) else {
      throw runtime.makeError(.typeError, "Bind must be called on a function")
    }
    let arguments = runtime.arguments(call)
    let prototype = try runtime.getPrototypeOf(target)
    let bound = runtime.heap.makeBoundFunction(
      BoundFunctionSlots(
        target: target, boundThis: arguments.first ?? .undefined,
        boundArguments: Array(arguments.dropFirst())),
      prototype: prototype)
    // Reading the target's length and name may run getters.
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(bound))
    var length = 0.0
    if try runtime.hasOwnProperty(target, runtime.keys.length),
      let targetLength = try runtime.get(target, runtime.keys.length, receiver: call.this).number
    {
      length = max(0, toIntegerOrInfinity(targetLength) - Double(max(arguments.count - 1, 0)))
    }
    let targetName = try runtime.get(target, runtime.keys.name, receiver: call.this)
    let name = targetName.string.map { runtime.heap.codeUnits(of: $0) } ?? []
    let boundName = JSValue.string(runtime.heap.makeString(Array("bound ".utf16) + name))
    runtime.defineFunctionProperties(bound, length: 0, name: boundName)
    _ = try? runtime.heap.defineOwnProperty(
      bound, runtime.keys.length, PropertyDescriptor(value: .number(length)))
    return .object(bound)
  }

  /// CreateListFromArrayLike ( obj ).
  ///
  /// ECMA-262 section 7.3.18: <https://tc39.es/ecma262/#sec-createlistfromarraylike>
  mutating func listFromArrayLike(_ value: JSValue) throws(JSThrow) -> [JSValue] {
    if value.isNullish { return [] }
    guard let object = value.object else {
      throw makeError(.typeError, "CreateListFromArrayLike called on a non-object")
    }
    let length = toLength(try toNumber(get(object, keys.length, receiver: value)))
    var list: [JSValue] = []
    for index in 0..<length {
      try countStep()
      list.append(try get(object, indexKey(index), receiver: value))
    }
    return list
  }

  /// The property key of an integer index: an array index below 2^32 - 1,
  /// a string above it (ToString of the number).
  mutating func indexKey(_ index: Int) -> PropertyKey {
    if index <= Int(PropertyKey.largestArrayIndex) { return .index(UInt32(index)) }
    return heap.propertyKey(numberToString(Double(index)))
  }
}
