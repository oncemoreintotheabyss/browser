extension JSHeap {
  /// [[Get]] ( P, Receiver ), which is OrdinaryGet, followed up the
  /// prototype chain with a loop. A data property gives its value. An
  /// accessor's getter is user code, so it is returned for the interpreter to
  /// call with `receiver`; an accessor without a getter gives undefined. The
  /// walk stops at a proxy, whose [[Get]] the interpreter runs.
  ///
  /// ECMA-262 section 10.1.8.1: <https://tc39.es/ecma262/#sec-ordinaryget>
  public func get(_ object: JSObject, _ key: PropertyKey, receiver: JSValue) -> GetResult {
    var cursor: JSObject? = object
    while let current = cursor {
      if isProxy(current) { return .proxy(current) }
      // A typed array's numeric keys never reach its prototype (10.4.5.4).
      if let index = typedArrayIndex(current, key) {
        return .value(typedArrayElement(current, at: index))
      }
      if let property = ownProperty(of: current, key) {
        guard property.isAccessor else { return .value(property.value) }
        if property.value.isUndefined { return .value(.undefined) }
        return .callGetter(property.value, receiver: receiver)
      }
      cursor = getPrototypeOf(current)
    }
    return .value(.undefined)
  }

  /// [[Get]] with the object as its own receiver: what `object[key]` does.
  public func get(_ object: JSObject, _ key: PropertyKey) -> GetResult {
    get(object, key, receiver: .object(object))
  }
}
