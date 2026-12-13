extension JSHeap {
  /// [[Delete]] ( P ), which is OrdinaryDelete: true if the property is gone
  /// afterwards, false if it is there and not configurable.
  ///
  /// ECMA-262 section 10.1.10.1: <https://tc39.es/ecma262/#sec-ordinarydelete>
  @discardableResult
  public mutating func delete(_ object: JSObject, _ key: PropertyKey) -> Bool {
    // A typed array's element cannot be deleted while it exists (10.4.5.6).
    if let index = typedArrayIndex(object, key) { return !isValidIntegerIndex(object, index) }
    guard let property = ownProperty(of: object, key) else { return true }
    guard property.attributes.contains(.configurable) else { return false }
    removeOwnProperty(of: object, key)
    // A mapped arguments object's index is unmapped too (10.4.4.5).
    if let index = key.arrayIndex { unmapArgument(object, index) }
    return true
  }
}
