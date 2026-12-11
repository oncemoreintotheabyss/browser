extension JSHeap {
  /// [[IsExtensible]] ( ), which is OrdinaryIsExtensible.
  ///
  /// ECMA-262 section 10.1.3.1: <https://tc39.es/ecma262/#sec-ordinaryisextensible>
  public func isExtensible(_ object: JSObject) -> Bool {
    objects[object.index].extensible
  }

  /// [[PreventExtensions]] ( ), which is OrdinaryPreventExtensions, except
  /// that a typed array whose length can change refuses (10.4.5.3).
  ///
  /// ECMA-262 section 10.1.4.1: <https://tc39.es/ecma262/#sec-ordinarypreventextensions>
  @discardableResult
  public mutating func preventExtensions(_ object: JSObject) -> Bool {
    if objects[object.index].kind == .typedArray, !isTypedArrayFixedLength(object) {
      return false
    }
    objects[object.index].extensible = false
    return true
  }
}
