import JSHeap

/// A proxy's [[GetPrototypeOf]], [[SetPrototypeOf]], [[IsExtensible]], and
/// [[PreventExtensions]].
extension JSRuntime {
  /// ECMA-262 section 10.5.1: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-getprototypeof>
  mutating func proxyGetPrototypeOf(_ proxy: JSObject) throws(JSThrow) -> JSObject? {
    if namespaceHandler(proxy) != nil { return nil }
    return try withProxyTrap(proxy, "getPrototypeOf") { runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else { return try runtime.getPrototypeOf(target) }
      let prototype = try runtime.callTrap(trap, proxyTrap, [])
      guard prototype.isObject || prototype.isNull else {
        throw runtime.proxyInvariantError(
          "getPrototypeOf", "the trap returned neither an object nor null")
      }
      // A caller such as the for-in walk may run user code while it still
      // needs the prototype, which nothing else may hold.
      if prototype.isObject { runtime.addToKeptObjects(prototype) }
      if try runtime.isExtensible(target) { return prototype.object }
      guard try runtime.getPrototypeOf(target) == prototype.object else {
        throw runtime.proxyInvariantError(
          "getPrototypeOf", "the trap did not return the prototype of a non-extensible target")
      }
      return prototype.object
    }
  }

  /// ECMA-262 section 10.5.2: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-setprototypeof-v>
  mutating func proxySetPrototypeOf(_ proxy: JSObject, to prototype: JSObject?) throws(JSThrow)
    -> Bool
  {
    // A namespace's [[SetPrototypeOf]] is SetImmutablePrototype.
    if namespaceHandler(proxy) != nil { return prototype == nil }
    return try withProxyTrap(proxy, "setPrototypeOf") { runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else {
        return try runtime.setPrototypeOf(target, to: prototype)
      }
      let value = prototype.map(JSValue.object) ?? .null
      guard runtime.toBoolean(try runtime.callTrap(trap, proxyTrap, [value])) else { return false }
      if try runtime.isExtensible(target) { return true }
      guard try runtime.getPrototypeOf(target) == prototype else {
        throw runtime.proxyInvariantError(
          "setPrototypeOf", "the trap succeeded but the non-extensible target kept its prototype")
      }
      return true
    }
  }

  /// ECMA-262 section 10.5.3: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-isextensible>
  mutating func proxyIsExtensible(_ proxy: JSObject) throws(JSThrow) -> Bool {
    if namespaceHandler(proxy) != nil { return false }
    return try withProxyTrap(proxy, "isExtensible") { runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else { return try runtime.isExtensible(target) }
      let result = runtime.toBoolean(try runtime.callTrap(trap, proxyTrap, []))
      guard try runtime.isExtensible(target) == result else {
        throw runtime.proxyInvariantError(
          "isExtensible", "the trap's result does not match the target's")
      }
      return result
    }
  }

  /// ECMA-262 section 10.5.4: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-preventextensions>
  mutating func proxyPreventExtensions(_ proxy: JSObject) throws(JSThrow) -> Bool {
    if namespaceHandler(proxy) != nil { return true }
    return try withProxyTrap(proxy, "preventExtensions") { runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else { return try runtime.preventExtensions(target) }
      let result = runtime.toBoolean(try runtime.callTrap(trap, proxyTrap, []))
      if result, try runtime.isExtensible(target) {
        throw runtime.proxyInvariantError(
          "preventExtensions", "the trap succeeded but the target is still extensible")
      }
      return result
    }
  }
}
