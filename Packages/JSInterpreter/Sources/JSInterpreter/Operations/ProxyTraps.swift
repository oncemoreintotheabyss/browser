import JSHeap

/// A proxy's handler and target, and the handler's trap for the internal
/// method being run, or nil when the handler has none (the method then
/// forwards to the target).
struct ProxyTrap {
  let handler: JSObject
  let target: JSObject
  let trap: JSValue?
}

/// What every internal method of a Proxy exotic object (ECMA-262 section
/// 10.5) starts with: ValidateNonRevokedProxy and GetMethod of the trap.
extension JSRuntime {
  /// Runs `body` with the proxy's trap for `name`, in a root scope that
  /// keeps the handler and the target alive however the trap revokes the
  /// proxy, and counted toward `maximumNestedRuns`, since a chain of
  /// proxies recurses.
  mutating func withProxyTrap<Result>(
    _ proxy: JSObject,
    _ name: String,
    _ body: (inout JSRuntime, ProxyTrap) throws(JSThrow) -> Result
  ) throws(JSThrow) -> Result {
    guard nestedRuns < maximumNestedRuns else {
      throw makeError(.rangeError, "Maximum call stack size exceeded")
    }
    nestedRuns += 1
    defer { nestedRuns -= 1 }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let (handler, target) = try validateNonRevokedProxy(proxy, name)
    _ = heap.root(.object(handler))
    _ = heap.root(.object(target))
    let trap = try getMethod(.object(handler), heap.propertyKey(name))
    _ = heap.root(trap)
    let proxyTrap = ProxyTrap(handler: handler, target: target, trap: trap.isUndefined ? nil : trap)
    return try body(&self, proxyTrap)
  }

  /// ValidateNonRevokedProxy ( proxy ): the handler and the target, or a
  /// TypeError for a revoked proxy.
  ///
  /// ECMA-262 section 10.5.14: <https://tc39.es/ecma262/#sec-validatenonrevokedproxy>
  mutating func validateNonRevokedProxy(_ proxy: JSObject, _ operation: String) throws(JSThrow)
    -> (handler: JSObject, target: JSObject)
  {
    guard let slots = heap.proxySlots(of: proxy), let handler = slots.handler,
      let target = slots.target
    else {
      throw makeError(.typeError, "Cannot perform '\(operation)' on a proxy that has been revoked")
    }
    return (handler, target)
  }

  /// Calls the trap with the handler as `this`, rooting what it returns in
  /// the scope `withProxyTrap` opened.
  mutating func callTrap(_ trap: JSValue, _ proxyTrap: ProxyTrap, _ arguments: [JSValue])
    throws(JSThrow) -> JSValue
  {
    let result = try callFunction(
      trap, this: .object(proxyTrap.handler), arguments: [.object(proxyTrap.target)] + arguments)
    _ = heap.root(result)
    return result
  }

  /// The TypeError of a trap whose result breaks an invariant.
  mutating func proxyInvariantError(_ trap: String, _ reason: String) -> JSThrow {
    makeError(.typeError, "'\(trap)' on proxy: \(reason)")
  }

  /// CompletePropertyDescriptor ( Desc ).
  ///
  /// ECMA-262 section 6.2.6.6: <https://tc39.es/ecma262/#sec-completepropertydescriptor>
  func completePropertyDescriptor(_ descriptor: PropertyDescriptor) -> PropertyDescriptor {
    var complete = descriptor
    if descriptor.isGenericDescriptor || descriptor.isDataDescriptor {
      complete.value = descriptor.value ?? .undefined
      complete.writable = descriptor.writable ?? false
    } else {
      complete.getter = descriptor.getter ?? .undefined
      complete.setter = descriptor.setter ?? .undefined
    }
    complete.enumerable = descriptor.enumerable ?? false
    complete.configurable = descriptor.configurable ?? false
    return complete
  }
}
