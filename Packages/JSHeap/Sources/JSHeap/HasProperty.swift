extension JSHeap {
  /// [[HasProperty]] ( P ), which is OrdinaryHasProperty: whether the object
  /// or anything on its prototype chain has the property. The walk is a loop,
  /// so a long chain cannot overflow the stack.
  ///
  /// ECMA-262 section 10.1.7.1: <https://tc39.es/ecma262/#sec-ordinaryhasproperty>
  public func hasProperty(_ object: JSObject, _ key: PropertyKey) -> Bool {
    var cursor: JSObject? = object
    while let current = cursor {
      // A typed array's numeric keys never reach its prototype (10.4.5.2).
      if let index = typedArrayIndex(current, key) { return isValidIntegerIndex(current, index) }
      if ownProperty(of: current, key) != nil { return true }
      // A proxy on the chain will need its own [[HasProperty]] here.
      cursor = getPrototypeOf(current)
    }
    return false
  }
}
