/// What an object refers to, for the collector, and what it holds outside
/// its row, for the sweep.
extension JSHeap {
  /// Appends every value the object refers to: its prototype, its named
  /// property values and keys, and its elements.
  func appendReferences(of object: JSObject, to worklist: inout [JSValue]) {
    let row = objects[object.index]
    worklist.append(row.prototype)
    if row.isDictionaryMode {
      let dictionary = dictionaries[row.dictionary]
      for case let key? in dictionary.keys { worklist.append(Self.value(ofKey: key)) }
      for property in dictionary.properties {
        worklist.append(property.value)
        worklist.append(property.setter)
      }
    } else {
      let slotCount = shapes.slotCount(of: row.shape)
      for slot in 0..<min(slotCount, ObjectRow.inlineSlotCount) { worklist.append(row.slots[slot]) }
      if row.overflow != SideTable<[JSValue]>.none {
        worklist.append(contentsOf: overflowSlots[row.overflow])
      }
    }
    if row.elements != SideTable<ElementStore>.none {
      worklist.append(contentsOf: elementStores[row.elements].referencedValues)
    }
  }

  /// Frees the side-table entries and host data of an object being swept.
  mutating func releaseSideTables(of row: ObjectRow, index: UInt32) {
    if row.isDictionaryMode { dictionaries.remove(row.dictionary) }
    if row.overflow != SideTable<[JSValue]>.none { overflowSlots.remove(row.overflow) }
    if row.elements != SideTable<ElementStore>.none { elementStores.remove(row.elements) }
    hostData[index] = nil
  }
}
