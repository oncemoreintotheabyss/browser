extension JSHeap {
  /// [[Set]] of the index equal to an array's length on the array itself,
  /// when nothing on its prototype chain can have that index: no proxy, no
  /// typed array, nothing in any element store. OrdinarySet then finds no
  /// property and CreateDataProperty appends a default element, which grows
  /// the length. Returns false, having done nothing, when any of that does
  /// not hold, for the ordinary path to decide.
  ///
  /// ECMA-262 section 10.1.9.2: <https://tc39.es/ecma262/#sec-ordinarysetwithowndescriptor>
  mutating func appendElement(_ array: JSObject, _ key: PropertyKey, _ value: JSValue) -> Bool {
    guard objects[array.index].kind == .array, objects[array.index].extensible,
      let index = key.arrayIndex
    else { return false }
    let elements = objects[array.index].elements
    guard elements != SideTable<ElementStore>.none, elementStores[elements].length == index,
      elementStores[elements].lengthWritable, prototypesHaveNoElements(array)
    else { return false }
    writeBarrier(array, storing: value)
    elementStores[elements].set(OwnProperty(attributes: .defaultData, value: value), at: index)
    elementStores[elements].length = index + 1
    return true
  }

  /// Whether every object on the prototype chain of `object` is one whose
  /// index properties are all in its element store, and that store is empty.
  private func prototypesHaveNoElements(_ object: JSObject) -> Bool {
    var cursor = objects[object.index].prototype.object
    while let current = cursor {
      let row = objects[current.index]
      switch row.kind {
      case .array, .boundFunction, .function, .hostFunction, .ordinary: break
      case .callableProxy, .environment, .mappedArguments, .proxy, .typedArray: return false
      }
      if row.elements != SideTable<ElementStore>.none {
        let store = elementStores[row.elements]
        guard store.dense.isEmpty, store.sparse.isEmpty else { return false }
      }
      cursor = row.prototype.object
    }
    return true
  }
}
