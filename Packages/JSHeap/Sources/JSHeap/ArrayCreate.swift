extension JSHeap {
  /// ArrayCreate ( length, proto ): a new Array exotic object with no
  /// elements and the given `length`. There are no intrinsics in this
  /// package, so the caller passes %Array.prototype% (or another prototype)
  /// itself.
  ///
  /// ECMA-262 section 10.4.2.2: <https://tc39.es/ecma262/#sec-arraycreate>
  public mutating func makeArray(length: UInt64 = 0, prototype: JSObject?)
    throws(ObjectOperationError) -> JSObject
  {
    guard length <= UInt64(UInt32.max) else { throw .invalidArrayLength }
    _ = arrayLengthKey()
    let array = makeObject(kind: .array, prototype: prototype)
    let elements = elementStore(of: array)
    elementStores[elements].length = UInt32(length)
    return array
  }

  /// The key `"length"`, made the first time an array needs it and kept
  /// alive by the collector from then on.
  mutating func arrayLengthKey() -> PropertyKey {
    if let lengthKey { return lengthKey }
    let made = propertyKey("length")
    lengthKey = made
    return made
  }

  /// The array's `length`.
  public func length(ofArray array: JSObject) -> UInt32 {
    precondition(isArray(array), "Not an array")
    return elementStores[objects[array.index].elements].length
  }
}
