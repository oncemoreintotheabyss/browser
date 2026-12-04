extension JSHeap {
  /// The [[DefineOwnProperty]] ( P, Desc ) of an Array exotic object:
  /// `length` goes through ArraySetLength, and defining an index at or past
  /// the length grows the length, unless the length is not writable.
  ///
  /// ECMA-262 section 10.4.2.1: <https://tc39.es/ecma262/#sec-array-exotic-objects-defineownproperty-p-desc>
  mutating func arrayDefineOwnProperty(
    _ array: JSObject,
    _ key: PropertyKey,
    _ descriptor: PropertyDescriptor
  ) throws(ObjectOperationError) -> Bool {
    if key == lengthKey { return try arraySetLength(array, descriptor) }
    guard let index = key.arrayIndex else {
      return ordinaryDefineOwnProperty(array, key, descriptor)
    }
    let elements = objects[array.index].elements
    let length = elementStores[elements].length
    if index >= length, !elementStores[elements].lengthWritable { return false }
    guard ordinaryDefineOwnProperty(array, key, descriptor) else { return false }
    if index >= length {
      // OrdinaryDefineOwnProperty(array, "length", lengthDesc) with the value
      // index + 1, which always succeeds: the length is writable.
      elementStores[elements].length = index + 1
    }
    return true
  }
}
