extension JSHeap {
  /// [[SetPrototypeOf]] ( V ), which is OrdinarySetPrototypeOf: false if the
  /// object is not extensible and the prototype would change, or if the new
  /// prototype chain would reach the object itself.
  ///
  /// ECMA-262 section 10.1.2.1: <https://tc39.es/ecma262/#sec-ordinarysetprototypeof>
  public mutating func setPrototypeOf(_ object: JSObject, to prototype: JSObject?) -> Bool {
    let current = getPrototypeOf(object)
    if current == prototype { return true }
    if !objects[object.index].extensible { return false }
    var cursor = prototype
    while let step = cursor {
      if step == object { return false }
      // A proxy's [[GetPrototypeOf]] is not the ordinary one, so the walk
      // stops at the first proxy (step 8.c.i).
      if isProxy(step) { break }
      cursor = getPrototypeOf(step)
    }
    let value = prototype.map(JSValue.object) ?? .null
    writeBarrier(object, storing: value)
    objects[object.index].prototype = value
    return true
  }
}
