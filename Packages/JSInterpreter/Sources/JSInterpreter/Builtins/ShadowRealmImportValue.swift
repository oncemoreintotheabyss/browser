import JSBytecode
import JSHeap

/// ShadowRealm.prototype.importValue: a module's export, loaded and
/// evaluated in the ShadowRealm, wrapped for the caller.
extension JSRuntime {
  /// ShadowRealm.prototype.importValue ( specifier, exportName ).
  ///
  /// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-shadowrealm.prototype.importvalue>
  static func shadowRealmImportValue(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let evalRealm = try runtime.thisShadowRealm(call, "importValue")
    let specifier = runtime.heap.repairedSwiftString(
      of: try runtime.toString(runtime.argument(call, 0)))
    let exportName = runtime.argument(call, 1)
    guard exportName.string != nil else {
      throw runtime.makeError(.typeError, "The export name must be a string")
    }
    return try runtime.importValue(
      specifier, exportName, callerRealm: runtime.currentRealmIndex, evalRealm: evalRealm)
  }

  /// ShadowRealmImportValue: a promise of the caller's realm for the
  /// export, which rejects with a TypeError whatever goes wrong.
  ///
  /// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-shadowrealmimportvalue>
  private mutating func importValue(
    _ specifier: String, _ exportName: JSValue, callerRealm: Int, evalRealm: Int
  ) throws(JSThrow) -> JSValue {
    let inner = makePromise(prototype: realms[evalRealm][.promisePrototype])
    let root = heap.makePersistentRoot(.object(inner))
    defer { heap.releasePersistentRoot(root) }
    let referrer = frames.last.map { codes[$0.codeID].referrer } ?? ""
    do {
      let request = ModuleRequest(specifier: specifier, attributes: [], isDeferred: false)
      try continueDynamicImport(inner, request, referrer: referrer, realm: evalRealm)
    } catch {
      if isInterrupted { throw error }
      rejectPromise(inner, error.value)
    }
    let onFulfilled = makeClosure(.shadowRealmImportFulfilled, length: 1, data: exportName)
    let capability = try newPromiseCapability(.object(realms[callerRealm][.promiseConstructor]))
    return performPromiseThen(
      inner, onFulfilled: .object(onFulfilled),
      onRejected: .object(realms[callerRealm].throwTypeError), capability)
  }

  /// ShadowRealmImportValue's onFulfilled: the namespace's own export
  /// named, wrapped for the caller's realm, or a TypeError.
  static func shadowRealmImportFulfilled(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let exports = runtime.argument(call, 0).object else { return .undefined }
    let key = try runtime.toPropertyKey(call.data)
    guard try runtime.hasOwnProperty(exports, key) else {
      throw runtime.makeError(.typeError, "The module has no such export")
    }
    let value = try runtime.get(exports, key, receiver: .object(exports))
    return try runtime.wrappedValue(value, in: runtime.currentRealmIndex)
  }
}
