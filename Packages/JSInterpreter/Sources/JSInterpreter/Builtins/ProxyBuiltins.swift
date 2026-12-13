import JSHeap

/// The Proxy constructor and `Proxy.revocable` (ECMA-262 section 28.2), and
/// a proxy's [[Call]] and [[Construct]] (10.5.12 and 10.5.13), which run as
/// the host function JSHeap gives a proxy of a callable target.
extension JSRuntime {
  mutating func installProxyBuiltins(_ context: inout RealmContext) {
    let proxy = makeBuiltin(
      "Proxy", length: 2, realm: context.index, prototype: context.realm.functionPrototype,
      isConstructor: true, Self.proxyConstructor)
    defineBuiltinProperty(context.realm.globalObject, heap.propertyKey("Proxy"), .object(proxy))
    defineMethod(proxy, "revocable", 2, context, Self.proxyRevocable)
  }

  /// Proxy ( target, handler ). It has no `prototype`: a proxy's prototype
  /// is its target's.
  ///
  /// ECMA-262 section 28.2.1.1: <https://tc39.es/ecma262/#sec-proxy-target-handler>
  static func proxyConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Proxy requires 'new'")
    }
    return .object(try runtime.proxyCreate(runtime.argument(call, 0), runtime.argument(call, 1)))
  }

  /// Proxy.revocable ( target, handler ): a new proxy, and a function that
  /// revokes it, in a new object.
  ///
  /// ECMA-262 section 28.2.2.1: <https://tc39.es/ecma262/#sec-proxy.revocable>
  static func proxyRevocable(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let proxy = try runtime.proxyCreate(runtime.argument(call, 0), runtime.argument(call, 1))
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(.object(proxy))
    // The revoker's [[RevocableProxy]] lives in internal slots, so revoking
    // can set it to null.
    let slots = runtime.makeObject(
      prototype: runtime.currentRealm.objectPrototype, slots: .revocableProxy,
      values: [.object(proxy)])
    _ = runtime.heap.root(.object(slots))
    let revoke = runtime.makeClosure(.proxyRevoke, length: 0, data: .object(slots))
    _ = runtime.heap.root(.object(revoke))
    let result = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    try runtime.createDataPropertyOrThrow(result, runtime.heap.propertyKey("proxy"), .object(proxy))
    try runtime.createDataPropertyOrThrow(
      result, runtime.heap.propertyKey("revoke"), .object(revoke))
    return .object(result)
  }

  /// A Proxy Revocation Function.
  ///
  /// ECMA-262 section 28.2.2.1.1: <https://tc39.es/ecma262/#sec-proxy-revocation-functions>
  static func proxyRevoke(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let slots = call.data.object,
      let proxy = runtime.heap.internalSlots(of: slots)?.values.first?.object
    else { return .undefined }
    runtime.heap.withInternalSlots(of: slots) { $0.values[0] = .null }
    runtime.heap.revokeProxy(proxy)
    return .undefined
  }

  /// ProxyCreate ( target, handler ).
  ///
  /// ECMA-262 section 10.5.15: <https://tc39.es/ecma262/#sec-proxycreate>
  mutating func proxyCreate(_ target: JSValue, _ handler: JSValue) throws(JSThrow) -> JSObject {
    guard let targetObject = target.object else {
      throw makeError(.typeError, "Cannot create proxy with a non-object as target")
    }
    guard let handlerObject = handler.object else {
      throw makeError(.typeError, "Cannot create proxy with a non-object as handler")
    }
    var call: HostFunctionSlots?
    if heap.isCallable(target) {
      call = HostFunctionSlots(
        function: closureNumber(.proxyCall), realm: UInt32(currentRealmIndex),
        isConstructor: heap.isConstructor(target))
    }
    return heap.makeProxy(target: targetObject, handler: handlerObject, call: call)
  }

  /// A proxy's [[Call]] ( thisArgument, argumentsList ), or its
  /// [[Construct]] ( argumentsList, newTarget ) when there is a new target.
  ///
  /// ECMA-262 sections 10.5.12 and 10.5.13:
  /// <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-call-thisargument-argumentslist>
  static func proxyCall(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    guard let proxy = call.callee.object else { return .undefined }
    runtime.stayInCallersRealm()
    let arguments = runtime.arguments(call)
    if call.newTarget.isUndefined {
      return try runtime.proxyApply(proxy, this: call.this, arguments: arguments)
    }
    return try runtime.proxyConstruct(proxy, arguments: arguments, newTarget: call.newTarget)
  }

  /// A proxy's [[Call]] is not a built-in function, so it runs in the
  /// realm of whoever called it, not the one the proxy was made in: its
  /// errors and its arguments array belong there.
  private mutating func stayInCallersRealm() {
    let realm: Int
    if let below = builtinCalls.dropLast().last, below.frameCount == frames.count {
      realm = Int(below.realm)
    } else if let frame = frames.last {
      realm = Int(codes[frame.codeID].realm)
    } else {
      realm = 0
    }
    builtinCalls[builtinCalls.count - 1].realm = UInt32(realm)
  }

  private mutating func proxyApply(_ proxy: JSObject, this: JSValue, arguments: [JSValue])
    throws(JSThrow) -> JSValue
  {
    try withProxyTrap(proxy, "apply") { runtime, proxyTrap throws(JSThrow) in
      guard let trap = proxyTrap.trap else {
        return try runtime.callFunction(.object(proxyTrap.target), this: this, arguments: arguments)
      }
      let argumentArray = try runtime.arrayFromList(arguments)
      _ = runtime.heap.root(argumentArray)
      return try runtime.callTrap(trap, proxyTrap, [this, argumentArray])
    }
  }

  private mutating func proxyConstruct(
    _ proxy: JSObject,
    arguments: [JSValue],
    newTarget: JSValue
  ) throws(JSThrow) -> JSValue {
    try withProxyTrap(proxy, "construct") { runtime, proxyTrap throws(JSThrow) in
      guard let trap = proxyTrap.trap else {
        return try runtime.constructFunction(
          .object(proxyTrap.target), arguments: arguments, newTarget: newTarget)
      }
      let argumentArray = try runtime.arrayFromList(arguments)
      _ = runtime.heap.root(argumentArray)
      let result = try runtime.callTrap(trap, proxyTrap, [argumentArray, newTarget])
      guard result.isObject else {
        throw runtime.proxyInvariantError("construct", "the trap returned a non-object")
      }
      return result
    }
  }
}
