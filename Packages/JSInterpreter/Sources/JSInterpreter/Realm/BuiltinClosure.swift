import JSHeap

/// The abstract closures the specification turns into functions while code
/// runs (CreateBuiltinFunction): a promise's resolving functions and the
/// like. Each Swift function is registered once per runtime; every function
/// object made from it carries its own captured values as its data.
/// Alphabetized.
enum BuiltinClosure: Hashable {
  case promiseCapabilityExecutor
  case promiseReject
  case promiseResolve

  var body: HostFunction {
    switch self {
    case .promiseCapabilityExecutor: JSRuntime.promiseCapabilityExecutor
    case .promiseReject: JSRuntime.promiseRejectFunction
    case .promiseResolve: JSRuntime.promiseResolveFunction
    }
  }
}

extension JSRuntime {
  /// CreateBuiltinFunction ( behaviour, length, name, additionalInternalSlots ):
  /// an anonymous built-in function of the running realm, with `data` as
  /// what it captured.
  ///
  /// ECMA-262 section 10.3.4: <https://tc39.es/ecma262/#sec-createbuiltinfunction>
  mutating func makeClosure(_ closure: BuiltinClosure, length: Int, data: JSValue) -> JSObject {
    let number: UInt32
    if let registered = closureNumbers[closure] {
      number = registered
    } else {
      number = register(closure.body)
      closureNumbers[closure] = number
    }
    let realm = currentRealmIndex
    let slots = HostFunctionSlots(
      function: number, realm: UInt32(realm), isConstructor: false, data: data)
    let function = heap.makeHostFunction(slots, prototype: realms[realm].functionPrototype)
    defineFunctionProperties(function, length: length, name: .string(heap.makeString("")))
    return function
  }
}
