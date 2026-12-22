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

  /// AddDisposableResource with a method of its own: the value is
  /// undefined, and the method is called with it as `this`.
  mutating func appendDisposableResource(_ capability: JSObject, value: JSValue, method: JSValue) {
    heap.withInternalSlots(of: capability) { $0.values += [value, method, .false] }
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
