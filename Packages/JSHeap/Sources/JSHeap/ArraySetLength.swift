import JSNumerics

extension JSHeap {
  /// ArraySetLength ( A, Desc ): change an array's `length`, deleting
  /// elements from the end when it shrinks, and stopping at the first one
  /// that cannot be deleted.
  ///
  /// ToUint32 and ToNumber of an object run user code, so an object as the
  /// new length throws `needsPrimitive`; the interpreter converts it first.
  ///
  /// ECMA-262 section 10.4.2.4: <https://tc39.es/ecma262/#sec-arraysetlength>
  mutating func arraySetLength(
    _ array: JSObject,
    _ descriptor: PropertyDescriptor
  ) throws(ObjectOperationError) -> Bool {
    let lengthKey = arrayLengthKey()
    guard let value = descriptor.value else {
      return ordinaryDefineOwnProperty(array, lengthKey, descriptor)
    }
    var newLengthDescriptor = descriptor
    // ToUint32 then ToNumber of the same primitive: neither is observable,
    // so one ToNumber serves both.
    let numberLength = try toNumber(value)
    let newLength = toUInt32(numberLength)
    guard Double(newLength) == numberLength else { throw .invalidArrayLength }
    newLengthDescriptor.value = .number(Double(newLength))
    let elements = objects[array.index].elements
    let oldLength = elementStores[elements].length
    if newLength >= oldLength {
      return ordinaryDefineOwnProperty(array, lengthKey, newLengthDescriptor)
    }
    if !elementStores[elements].lengthWritable { return false }
    // Making the length read-only waits until the elements are deleted, in
    // case one of them cannot be.
    let newWritable = newLengthDescriptor.writable ?? true
    newLengthDescriptor.writable = true
    guard ordinaryDefineOwnProperty(array, lengthKey, newLengthDescriptor) else { return false }
    truncateDenseElements(of: elements, to: newLength)
    for index in elementIndices(of: array).reversed() where index >= newLength {
      if !delete(array, .index(index)) {
        newLengthDescriptor.value = .number(Double(index) + 1)
        if !newWritable { newLengthDescriptor.writable = false }
        _ = ordinaryDefineOwnProperty(array, lengthKey, newLengthDescriptor)
        return false
      }
    }
    if !newWritable {
      _ = ordinaryDefineOwnProperty(array, lengthKey, PropertyDescriptor(writable: false))
    }
    return true
  }

  /// Deletes at once the dense elements at or past `newLength`, when no
  /// sparse element is there: they are all configurable data properties, so
  /// deleting them one by one from the end would succeed for each.
  private mutating func truncateDenseElements(of elements: UInt32, to newLength: UInt32) {
    let start = Int(newLength)
    guard start < elementStores[elements].dense.count,
      !elementStores[elements].sparse.keys.contains(where: { $0 >= newLength })
    else { return }
    elementStores[elements].dense.removeSubrange(start...)
    while elementStores[elements].dense.last?.isEmpty == true {
      elementStores[elements].dense.removeLast()
    }
  }
}
