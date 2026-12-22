import JSHeap

/// A proxy's [[GetOwnProperty]] and [[DefineOwnProperty]], with the
/// invariants that keep a trap from lying about the target's
/// non-configurable properties.
extension JSRuntime {
  /// ECMA-262 section 10.5.5: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-getownproperty-p>
  mutating func proxyGetOwnProperty(_ proxy: JSObject, _ key: PropertyKey) throws(JSThrow)
    -> PropertyDescriptor?
  {
    if let handler = namespaceHandler(proxy) {
      return try namespaceGetOwnProperty(proxy, handler, key)
    }
    return try withProxyTrap(proxy, "getOwnPropertyDescriptor") {
      runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else { return try runtime.getOwnProperty(target, key) }
      let result = try runtime.callTrap(trap, proxyTrap, [runtime.keyValue(key)])
      guard result.isObject || result.isUndefined else {
        throw runtime.proxyInvariantError(
          "getOwnPropertyDescriptor", "the trap returned neither an object nor undefined")
      }
      let targetDescriptor = try runtime.getOwnProperty(target, key)
      guard result.isObject else {
        try runtime.checkReportedMissing(target, targetDescriptor)
        return nil
      }
      let extensible = try runtime.isExtensible(target)
      let descriptor = runtime.completePropertyDescriptor(try runtime.toPropertyDescriptor(result))
      runtime.keepDescriptorValues(descriptor)
      try runtime.checkReported(descriptor, targetDescriptor, extensible: extensible)
      return descriptor
    }
  }

  /// Keeps the value, getter, and setter a trap reported alive until the
  /// job ends, since the caller may run user code before it is done with
  /// them.
  private mutating func keepDescriptorValues(_ descriptor: PropertyDescriptor) {
    for value in [descriptor.value, descriptor.getter, descriptor.setter] {
      guard let value, value.isObject || value.isString || value.isSymbol || value.isBigInt else {
        continue
      }
      addToKeptObjects(value)
    }
  }

  /// [[GetOwnProperty]] steps 9.b to 9.e: a trap may hide a property only
  /// if it is configurable and the target extensible.
  private mutating func checkReportedMissing(
    _ target: JSObject,
    _ targetDescriptor: PropertyDescriptor?
  ) throws(JSThrow) {
    guard let targetDescriptor else { return }
    if targetDescriptor.configurable == false {
      throw proxyInvariantError(
        "getOwnPropertyDescriptor", "the trap hid a non-configurable property")
    }
    if try !isExtensible(target) {
      throw proxyInvariantError(
        "getOwnPropertyDescriptor", "the trap hid a property of a non-extensible target")
    }
  }

  /// [[GetOwnProperty]] steps 13 to 17: the descriptor a trap reports must
  /// be one the target could have.
  private mutating func checkReported(
    _ descriptor: PropertyDescriptor,
    _ targetDescriptor: PropertyDescriptor?,
    extensible: Bool
  ) throws(JSThrow) {
    guard
      heap.isCompatiblePropertyDescriptor(
        extensible: extensible, descriptor, current: targetDescriptor)
    else {
      throw proxyInvariantError(
        "getOwnPropertyDescriptor", "the trap reported a descriptor the target cannot have")
    }
    guard descriptor.configurable == false else { return }
    if targetDescriptor == nil || targetDescriptor?.configurable == true {
      throw proxyInvariantError(
        "getOwnPropertyDescriptor",
        "the trap reported a non-configurable property the target does not have")
    }
    if descriptor.writable == false, targetDescriptor?.writable == true {
      throw proxyInvariantError(
        "getOwnPropertyDescriptor",
        "the trap reported a non-writable property the target has as writable")
    }
  }

  /// ECMA-262 section 10.5.6: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-defineownproperty-p-desc>
  mutating func proxyDefineOwnProperty(
    _ proxy: JSObject,
    _ key: PropertyKey,
    _ descriptor: PropertyDescriptor
  ) throws(JSThrow) -> Bool {
    if let handler = namespaceHandler(proxy) {
      return try namespaceDefineOwnProperty(proxy, handler, key, descriptor)
    }
    return try withProxyTrap(proxy, "defineProperty") { runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else {
        return try runtime.defineOwnProperty(target, key, descriptor)
      }
      let descriptorObject = JSValue.object(runtime.fromPropertyDescriptor(descriptor))
      _ = runtime.heap.root(descriptorObject)
      let result = try runtime.callTrap(trap, proxyTrap, [runtime.keyValue(key), descriptorObject])
      guard runtime.toBoolean(result) else { return false }
      let targetDescriptor = try runtime.getOwnProperty(target, key)
      let extensible = try runtime.isExtensible(target)
      try runtime.checkDefined(descriptor, targetDescriptor, extensible: extensible)
      return true
    }
  }

  /// [[DefineOwnProperty]] steps 14 to 16: a trap that says it defined a
  /// property must have left the target able to have it.
  private mutating func checkDefined(
    _ descriptor: PropertyDescriptor,
    _ targetDescriptor: PropertyDescriptor?,
    extensible: Bool
  ) throws(JSThrow) {
    let settingConfigurableFalse = descriptor.configurable == false
    guard let targetDescriptor else {
      if !extensible {
        throw proxyInvariantError(
          "defineProperty", "the trap added a property to a non-extensible target")
      }
      if settingConfigurableFalse {
        throw proxyInvariantError(
          "defineProperty",
          "the trap defined a non-configurable property the target does not have")
      }
      return
    }
    guard
      heap.isCompatiblePropertyDescriptor(
        extensible: extensible, descriptor, current: targetDescriptor)
    else {
      throw proxyInvariantError(
        "defineProperty", "the trap defined a property incompatible with the target's")
    }
    if settingConfigurableFalse, targetDescriptor.configurable == true {
      throw proxyInvariantError(
        "defineProperty",
        "the trap defined a non-configurable property the target has as configurable")
    }
    if targetDescriptor.isDataDescriptor, targetDescriptor.configurable == false,
      targetDescriptor.writable == true, descriptor.writable == false
    {
      throw proxyInvariantError(
        "defineProperty", "the trap made a property non-writable that the target has as writable")
    }
  }
}
