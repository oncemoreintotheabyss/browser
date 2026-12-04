extension JSHeap {
  /// [[IsExtensible]] ( ), which is OrdinaryIsExtensible.
  ///
  /// ECMA-262 section 10.1.3.1: <https://tc39.es/ecma262/#sec-ordinaryisextensible>
  public func isExtensible(_ object: JSObject) -> Bool {
    objects[object.index].extensible
  }

  /// [[PreventExtensions]] ( ), which is OrdinaryPreventExtensions. Always
  /// succeeds for the kinds of object here.
  ///
  /// ECMA-262 section 10.1.4.1: <https://tc39.es/ecma262/#sec-ordinarypreventextensions>
  @discardableResult
  public mutating func preventExtensions(_ object: JSObject) -> Bool {
    objects[object.index].extensible = false
    return true
  }
}
