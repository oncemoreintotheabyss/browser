extension JSHeap {
  /// [[GetPrototypeOf]] ( ): the object's [[Prototype]], or nil for null.
  /// The ordinary method; a proxy's runs in the interpreter.
  ///
  /// ECMA-262 section 10.1.1:
  /// <https://tc39.es/ecma262/#sec-ordinary-object-internal-methods-and-internal-slots-getprototypeof>
  public func getPrototypeOf(_ object: JSObject) -> JSObject? {
    objects[object.index].prototype.object
  }
}
