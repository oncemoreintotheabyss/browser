import JSHeap

/// The abstract closures the specification turns into functions while code
/// runs (CreateBuiltinFunction): a promise's resolving functions and the
/// like. Each Swift function is registered once per runtime; every function
/// object made from it carries its own captured values as its data.
/// Alphabetized.
enum BuiltinClosure: Hashable {
  case arrayFromAsyncFulfilled
  case arrayFromAsyncRejected
  case asyncDisposeFromSyncMethod
  case asyncDisposeResourcesFulfilled
  case asyncDisposeResourcesRejected
  case asyncFromSyncIteratorClose
  case asyncFromSyncIteratorUnwrap
  case asyncFunctionAwaitFulfilled
  case asyncFunctionAwaitRejected
  case asyncGeneratorAwaitReturnFulfilled
  case asyncGeneratorAwaitReturnRejected
  case collatorCompareFunction
  case dateTimeFormatFunction
  case disposableStackAdoptCallback
  case dynamicImportFulfilled
  case dynamicImportLoaded
  case dynamicImportRejected
  case moduleAsyncFulfilled
  case moduleAsyncRejected
  case numberFormatFunction
  case promiseAllResolveElement
  case promiseAllSettledRejectElement
  case promiseAllSettledResolveElement
  case promiseAnyRejectElement
  case promiseCapabilityExecutor
  case promiseCatchFinally
  case promiseReject
  case promiseResolve
  case promiseThenFinally
  case promiseThrower
  case promiseValueThunk
  case proxyCall
  case proxyRevoke
  case shadowRealmImportFulfilled
  case shadowRealmWrappedCall

  var body: HostFunction {
    switch self {
    case .arrayFromAsyncFulfilled: JSRuntime.arrayFromAsyncFulfilled
    case .arrayFromAsyncRejected: JSRuntime.arrayFromAsyncRejected
    case .asyncDisposeFromSyncMethod: JSRuntime.asyncDisposeFromSyncMethod
    case .asyncDisposeResourcesFulfilled: JSRuntime.asyncDisposeResourcesFulfilled
    case .asyncDisposeResourcesRejected: JSRuntime.asyncDisposeResourcesRejected
    case .asyncFromSyncIteratorClose: JSRuntime.asyncFromSyncIteratorClose
    case .asyncFromSyncIteratorUnwrap: JSRuntime.asyncFromSyncIteratorUnwrap
    case .asyncFunctionAwaitFulfilled: JSRuntime.asyncFunctionAwaitFulfilled
    case .asyncFunctionAwaitRejected: JSRuntime.asyncFunctionAwaitRejected
    case .asyncGeneratorAwaitReturnFulfilled: JSRuntime.asyncGeneratorAwaitReturnFulfilled
    case .asyncGeneratorAwaitReturnRejected: JSRuntime.asyncGeneratorAwaitReturnRejected
    case .collatorCompareFunction: JSRuntime.collatorCompareFunction
    case .dateTimeFormatFunction: JSRuntime.dateTimeFormatFunction
    case .disposableStackAdoptCallback: JSRuntime.disposableStackAdoptCallback
    case .dynamicImportFulfilled: JSRuntime.dynamicImportFulfilled
    case .dynamicImportLoaded: JSRuntime.dynamicImportLoaded
    case .dynamicImportRejected: JSRuntime.dynamicImportRejected
    case .moduleAsyncFulfilled: JSRuntime.moduleAsyncFulfilled
    case .moduleAsyncRejected: JSRuntime.moduleAsyncRejected
    case .numberFormatFunction: JSRuntime.numberFormatFunction
    case .promiseAllResolveElement: JSRuntime.promiseAllResolveElement
    case .promiseAllSettledRejectElement: JSRuntime.promiseAllSettledRejectElement
    case .promiseAllSettledResolveElement: JSRuntime.promiseAllSettledResolveElement
    case .promiseAnyRejectElement: JSRuntime.promiseAnyRejectElement
    case .promiseCapabilityExecutor: JSRuntime.promiseCapabilityExecutor
    case .promiseCatchFinally: JSRuntime.promiseCatchFinally
    case .promiseReject: JSRuntime.promiseRejectFunction
    case .promiseResolve: JSRuntime.promiseResolveFunction
    case .promiseThenFinally: JSRuntime.promiseThenFinally
    case .promiseThrower: JSRuntime.promiseThrower
    case .promiseValueThunk: JSRuntime.promiseValueThunk
    case .proxyCall: JSRuntime.proxyCall
    case .proxyRevoke: JSRuntime.proxyRevoke
    case .shadowRealmImportFulfilled: JSRuntime.shadowRealmImportFulfilled
    case .shadowRealmWrappedCall: JSRuntime.shadowRealmWrappedCall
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
    let realm = currentRealmIndex
    let slots = HostFunctionSlots(
      function: closureNumber(closure), realm: UInt32(realm), isConstructor: false, data: data)
    let function = heap.makeHostFunction(slots, prototype: realms[realm].functionPrototype)
    defineFunctionProperties(function, length: length, name: .string(heap.makeString("")))
    return function
  }

  /// The closure's number in the host function table, registered the first
  /// time it is asked for.
  mutating func closureNumber(_ closure: BuiltinClosure) -> UInt32 {
    if let registered = closureNumbers[closure] { return registered }
    let number = register(closure.body)
    closureNumbers[closure] = number
    return number
  }
}
