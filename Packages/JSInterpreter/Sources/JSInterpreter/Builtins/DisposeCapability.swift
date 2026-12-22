import JSHeap

/// DisposeCapability Records and their abstract operations, which
/// DisposableStack and `using` declarations share (ECMA-262 section 7.5).
/// A capability is an object with no prototype that no script can reach,
/// holding its resources as `disposeCapability` internal slots.
extension JSRuntime {
  /// NewDisposeCapability ( ).
  ///
  /// ECMA-262 section 7.5.2: <https://tc39.es/ecma262/#sec-newdisposecapability>
  mutating func makeDisposeCapability() -> JSObject {
    let capability = heap.makeObject(prototype: nil)
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.disposeCapability.rawValue, values: []), of: capability)
    return capability
  }

  /// AddDisposableResource ( disposeCapability, V, hint [ , method ] ) for
  /// the sync-dispose hint: a null or undefined value is skipped; otherwise
  /// the value must be an Object with a callable @@dispose.
  ///
  /// ECMA-262 section 7.5.3: <https://tc39.es/ecma262/#sec-adddisposableresource>
  mutating func addDisposableResource(_ capability: JSObject, _ value: JSValue)
    throws(JSThrow)
  {
    if value.isNullish { return }
    guard value.isObject else {
      throw makeError(.typeError, "\(display(value)) is not an object and cannot be disposed")
    }
    let method = try getMethod(value, .symbol(symbols.dispose))
    if method.isUndefined {
      throw makeError(.typeError, "\(display(value)) has no Symbol.dispose method")
    }
    appendDisposableResource(capability, value: value, method: method)
  }

  /// AddDisposableResource ( disposeCapability, V, hint [ , method ] ) for
  /// the async-dispose hint: a null or undefined value is kept with no
  /// method, so disposing awaits once for it; otherwise the value must be
  /// an Object with a callable @@asyncDispose, or else @@dispose.
  ///
  /// ECMA-262 section 7.5.3: <https://tc39.es/ecma262/#sec-adddisposableresource>
  mutating func addAsyncDisposableResource(_ capability: JSObject, _ value: JSValue)
    throws(JSThrow)
  {
    if value.isNullish {
      appendDisposableResource(capability, value: .undefined, method: .undefined, isAsync: true)
      return
    }
    guard value.isObject else {
      throw makeError(.typeError, "\(display(value)) is not an object and cannot be disposed")
    }
    let method = try asyncDisposeMethod(value)
    if method.isUndefined {
      throw makeError(
        .typeError, "\(display(value)) has no Symbol.asyncDispose or Symbol.dispose method")
    }
    appendDisposableResource(capability, value: value, method: method, isAsync: true)
  }

  /// GetDisposeMethod ( V, async-dispose ): @@asyncDispose, or else
  /// @@dispose wrapped in a closure that returns a promise.
  ///
  /// ECMA-262 section 7.5.5: <https://tc39.es/ecma262/#sec-getdisposemethod>
  private mutating func asyncDisposeMethod(_ value: JSValue) throws(JSThrow) -> JSValue {
    let asyncMethod = try getMethod(value, .symbol(symbols.asyncDispose))
    if !asyncMethod.isUndefined { return asyncMethod }
    let method = try getMethod(value, .symbol(symbols.dispose))
    if method.isUndefined { return method }
    return .object(makeClosure(.asyncDisposeFromSyncMethod, length: 0, data: method))
  }

  /// The closure GetDisposeMethod wraps a @@dispose method in: calls it
  /// with this `this`, and returns a promise resolved with undefined, or
  /// rejected with what it threw.
  static func asyncDisposeFromSyncMethod(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let constructor = JSValue.object(runtime.currentRealm[.promiseConstructor])
    let capability = try runtime.newPromiseCapability(constructor)
    for value in capability.values { _ = runtime.heap.root(value) }
    do throws(JSThrow) {
      _ = try runtime.callFunction(call.data, this: call.this, arguments: [])
    } catch {
      _ = try runtime.callFunction(capability.reject, this: .undefined, arguments: [error.value])
      return capability.promise
    }
    _ = try runtime.callFunction(capability.resolve, this: .undefined, arguments: [.undefined])
    return capability.promise
  }

  /// AddDisposableResource with a method of its own: the value is
  /// undefined, and the method is called with it as `this`.
  mutating func appendDisposableResource(
    _ capability: JSObject,
    value: JSValue,
    method: JSValue,
    isAsync: Bool = false
  ) {
    heap.withInternalSlots(of: capability) { $0.values += [value, method, .boolean(isAsync)] }
  }

  /// DisposeResources ( disposeCapability, completion ) for sync-dispose
  /// resources: calls each dispose method, newest first, and throws what
  /// the completion and the methods threw, each later error wrapping the
  /// one before in a SuppressedError.
  ///
  /// ECMA-262 section 7.5.6: <https://tc39.es/ecma262/#sec-disposeresources>
  mutating func disposeResources(_ capability: JSObject, completion: JSThrow?) throws(JSThrow) {
    let resources = heap.internalSlots(of: capability)?.values ?? []
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    for value in resources { _ = heap.root(value) }
    heap.withInternalSlots(of: capability) { $0.values = [] }
    var thrown = completion?.value
    if let thrown { _ = heap.root(thrown) }
    for start in stride(from: resources.count - 3, through: 0, by: -3) {
      let method = resources[start + 1]
      if method.isUndefined { continue }
      do {
        _ = try callFunction(method, this: resources[start], arguments: [])
      } catch {
        thrown =
          thrown.map { makeSuppressedError(error: error.value, suppressed: $0) } ?? error.value
        if let thrown { _ = heap.root(thrown) }
      }
    }
    if let thrown { throw JSThrow(thrown) }
  }
}
