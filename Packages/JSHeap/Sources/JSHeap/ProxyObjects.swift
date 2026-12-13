/// A proxy's [[ProxyTarget]] and [[ProxyHandler]]: both objects, or both
/// nil once the proxy is revoked.
public struct ProxySlots: Hashable, Sendable {
  public var target: JSObject?
  public var handler: JSObject?

  public init(target: JSObject?, handler: JSObject?) {
    self.target = target
    self.handler = handler
  }
}

/// Proxy exotic objects (10.5). Every internal method of a proxy calls its
/// handler's traps, which is user code, so the interpreter runs them; this
/// package keeps the slots, gives a proxy whose target is callable its
/// [[Call]] and [[Construct]] as a host function the interpreter names,
/// and stops its own walks up a prototype chain at a proxy (`GetResult`,
/// `SetResult`, and `HasPropertyResult` say which). Asked directly, a
/// proxy's own internal methods here see an empty, non-extensible object
/// with a null prototype.
extension JSHeap {
  /// ProxyCreate's new object, given a target and handler the caller has
  /// checked are objects. `call` is the host function that runs the
  /// proxy's [[Call]] (and [[Construct]], if it says so): given exactly when
  /// the target is callable.
  ///
  /// ECMA-262 section 10.5.14: <https://tc39.es/ecma262/#sec-proxycreate>
  public mutating func makeProxy(target: JSObject, handler: JSObject, call: HostFunctionSlots?)
    -> JSObject
  {
    precondition((call != nil) == isCallable(.object(target)), "A proxy's [[Call]] is its target's")
    let proxy = makeObject(kind: call == nil ? .proxy : .callableProxy, prototype: nil)
    objects[proxy.index].extensible = false
    if let call {
      writeBarrier(proxy, storing: call.data)
      objects[proxy.index].callable = callables.insert(.host(call))
    }
    writeBarrier(proxy, storing: .object(target))
    writeBarrier(proxy, storing: .object(handler))
    proxies[proxy.index] = ProxySlots(target: target, handler: handler)
    return proxy
  }

  /// Whether the object is a proxy exotic object, revoked or not.
  public func isProxy(_ object: JSObject) -> Bool {
    objects[object.index].kind.isProxy
  }

  /// The proxy's target and handler, or nil for an object that is not a
  /// proxy.
  public func proxySlots(of object: JSObject) -> ProxySlots? {
    guard isProxy(object) else { return nil }
    return proxies[object.index]
  }

  /// Revokes the proxy: its target and handler become null. A revoked
  /// proxy keeps [[Call]] and [[Construct]] if it had them.
  ///
  /// ECMA-262 section 28.2.2.1.1: <https://tc39.es/ecma262/#sec-proxy-revocation-functions>
  public mutating func revokeProxy(_ proxy: JSObject) {
    precondition(isProxy(proxy), "Not a proxy")
    proxies[proxy.index] = ProxySlots(target: nil, handler: nil)
  }
}
