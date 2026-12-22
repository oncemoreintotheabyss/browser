import JSHeap

/// A proxy's [[HasProperty]], [[Get]], [[Set]], and [[Delete]].
extension JSRuntime {
  /// ECMA-262 section 10.5.7: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-hasproperty-p>
  mutating func proxyHasProperty(_ proxy: JSObject, _ key: PropertyKey) throws(JSThrow) -> Bool {
    if let handler = namespaceHandler(proxy) {
      return try namespaceHasProperty(proxy, handler, key)
    }
    return try withProxyTrap(proxy, "has") { runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else { return try runtime.hasProperty(target, key) }
      let result = runtime.toBoolean(try runtime.callTrap(trap, proxyTrap, [runtime.keyValue(key)]))
      if !result, let targetDescriptor = try runtime.getOwnProperty(target, key) {
        if targetDescriptor.configurable == false {
          throw runtime.proxyInvariantError("has", "the trap hid a non-configurable property")
        }
        if try !runtime.isExtensible(target) {
          throw runtime.proxyInvariantError(
            "has", "the trap hid a property of a non-extensible target")
        }
      }
      return result
    }
  }

  /// ECMA-262 section 10.5.8: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-get-p-receiver>
  mutating func proxyGet(_ proxy: JSObject, _ key: PropertyKey, receiver: JSValue)
    throws(JSThrow) -> JSValue
  {
    if let handler = namespaceHandler(proxy) { return try namespaceGet(proxy, handler, key) }
    return try withProxyTrap(proxy, "get") { runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else {
        return try runtime.get(target, key, receiver: receiver)
      }
      let value = try runtime.callTrap(trap, proxyTrap, [runtime.keyValue(key), receiver])
      guard let targetDescriptor = try runtime.getOwnProperty(target, key),
        targetDescriptor.configurable == false
      else { return value }
      if targetDescriptor.isDataDescriptor, targetDescriptor.writable == false,
        !runtime.heap.sameValue(value, targetDescriptor.value ?? .undefined)
      {
        throw runtime.proxyInvariantError(
          "get", "the trap's value differs from a non-writable, non-configurable property's")
      }
      if targetDescriptor.isAccessorDescriptor, targetDescriptor.getter?.isUndefined ?? true,
        !value.isUndefined
      {
        throw runtime.proxyInvariantError(
          "get", "the trap returned a value for a non-configurable accessor with no getter")
      }
      return value
    }
  }

  /// ECMA-262 section 10.5.9: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-set-p-v-receiver>
  mutating func proxySet(
    _ proxy: JSObject,
    _ key: PropertyKey,
    _ value: JSValue,
    receiver: JSValue
  ) throws(JSThrow) -> Bool {
    // A module namespace's [[Set]] always fails.
    if namespaceHandler(proxy) != nil { return false }
    return try withProxyTrap(proxy, "set") { runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else {
        return try runtime.set(target, key, value, receiver: receiver)
      }
      let arguments = [runtime.keyValue(key), value, receiver]
      guard runtime.toBoolean(try runtime.callTrap(trap, proxyTrap, arguments)) else {
        return false
      }
      guard let targetDescriptor = try runtime.getOwnProperty(target, key),
        targetDescriptor.configurable == false
      else { return true }
      if targetDescriptor.isDataDescriptor, targetDescriptor.writable == false,
        !runtime.heap.sameValue(value, targetDescriptor.value ?? .undefined)
      {
        throw runtime.proxyInvariantError(
          "set", "the trap changed a non-writable, non-configurable property")
      }
      if targetDescriptor.isAccessorDescriptor, targetDescriptor.setter?.isUndefined ?? true {
        throw runtime.proxyInvariantError(
          "set", "the trap set a non-configurable accessor with no setter")
      }
      return true
    }
  }

  /// ECMA-262 section 10.5.10: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-delete-p>
  mutating func proxyDelete(_ proxy: JSObject, _ key: PropertyKey) throws(JSThrow) -> Bool {
    if let handler = namespaceHandler(proxy) { return try namespaceDelete(proxy, handler, key) }
    return try withProxyTrap(proxy, "deleteProperty") { runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else { return try runtime.delete(target, key) }
      let result = try runtime.callTrap(trap, proxyTrap, [runtime.keyValue(key)])
      guard runtime.toBoolean(result) else { return false }
      guard let targetDescriptor = try runtime.getOwnProperty(target, key) else { return true }
      if targetDescriptor.configurable == false {
        throw runtime.proxyInvariantError(
          "deleteProperty", "the trap deleted a non-configurable property")
      }
      if try !runtime.isExtensible(target) {
        throw runtime.proxyInvariantError(
          "deleteProperty", "the trap deleted a property of a non-extensible target")
      }
      return true
    }
  }

  /// OrdinarySetWithOwnDescriptor steps 2.c to 2.e on a receiver that is a
  /// proxy: what JSHeap's [[Set]] leaves to the interpreter
  /// (`SetResult.defineOnReceiver`).
  ///
  /// ECMA-262 section 10.1.9.2: <https://tc39.es/ecma262/#sec-ordinarysetwithowndescriptor>
  mutating func setOnReceiver(_ receiver: JSObject, _ key: PropertyKey, _ value: JSValue)
    throws(JSThrow) -> Bool
  {
    guard let existing = try getOwnProperty(receiver, key) else {
      return try defineOwnProperty(receiver, key, .data(value))
    }
    if existing.isAccessorDescriptor || existing.writable == false { return false }
    return try defineOwnProperty(receiver, key, PropertyDescriptor(value: value))
  }
}
