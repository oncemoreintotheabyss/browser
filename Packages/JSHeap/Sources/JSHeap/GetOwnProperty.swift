extension JSHeap {
  /// [[GetOwnProperty]] ( P ), which is OrdinaryGetOwnProperty: a fully
  /// populated descriptor of the object's own property, or nil when it has
  /// none. An array's `length` is reported like any other data property.
  ///
  /// ECMA-262 section 10.1.5.1: <https://tc39.es/ecma262/#sec-ordinarygetownproperty>
  public func getOwnProperty(_ object: JSObject, _ key: PropertyKey) -> PropertyDescriptor? {
    ownProperty(of: object, key)?.descriptor
  }
}
