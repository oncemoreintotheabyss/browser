extension JSHeap {
  /// [[OwnPropertyKeys]] ( ), which is OrdinaryOwnPropertyKeys: array
  /// indices in ascending order, then String keys in the order they were
  /// created, then Symbol keys in the order they were created. An array's
  /// `length` was created with the array, so it is the first String key.
  ///
  /// ECMA-262 section 10.1.11.1: <https://tc39.es/ecma262/#sec-ordinaryownpropertykeys>
  public func ownPropertyKeys(_ object: JSObject) -> [PropertyKey] {
    var keys = elementIndices(of: object).map(PropertyKey.index)
    // A typed array's elements, unless it is out of bounds (10.4.5.7).
    if objects[object.index].kind == .typedArray, let length = typedArrayLength(of: object) {
      keys = (0..<UInt32(length)).map(PropertyKey.index)
    }
    if isArray(object), let lengthKey { keys.append(lengthKey) }
    let named = namedKeys(of: object)
    keys.append(contentsOf: named.filter { $0.symbol == nil })
    keys.append(contentsOf: named.filter { $0.symbol != nil })
    return keys
  }
}
