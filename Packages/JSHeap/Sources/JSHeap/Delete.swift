extension JSHeap {
  /// [[Delete]] ( P ), which is OrdinaryDelete: true if the property is gone
  /// afterwards, false if it is there and not configurable.
  ///
  /// ECMA-262 section 10.1.10.1: <https://tc39.es/ecma262/#sec-ordinarydelete>
  @discardableResult
  public mutating func delete(_ object: JSObject, _ key: PropertyKey) -> Bool {
    guard let property = ownProperty(of: object, key) else { return true }
    guard property.attributes.contains(.configurable) else { return false }
    removeOwnProperty(of: object, key)
    return true
  }
}
