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
      // An environment has slots but no shape, and uses all of them.
      let slotCount =
        row.kind == .environment ? ObjectRow.inlineSlotCount : shapes.slotCount(of: row.shape)
      for slot in 0..<min(slotCount, ObjectRow.inlineSlotCount) { worklist.append(row.slots[slot]) }
      if row.overflow != SideTable<[JSValue]>.none {
        worklist.append(contentsOf: overflowSlots[row.overflow])
      }
    }
    if row.elements != SideTable<ElementStore>.none {
      worklist.append(contentsOf: elementStores[row.elements].referencedValues)
    }
    if row.callable != SideTable<CallableSlots>.none {
      worklist.append(contentsOf: callables[row.callable].referencedValues)
    }
    if row.kind == .typedArray, let view = typedArrays[object.index] {
      worklist.append(.object(view.buffer))
    }
    if !internalSlots.isEmpty, let slots = internalSlots[object.index] {
      worklist.append(contentsOf: slots.values)
      worklist.append(contentsOf: slots.weakCells.map(\.heldValue))
      worklist.append(contentsOf: slots.finalized)
    }
  }

  /// Frees the side-table entries and host data of an object being swept.
  mutating func releaseSideTables(of row: ObjectRow, index: UInt32) {
    if row.isDictionaryMode { dictionaries.remove(row.dictionary) }
    if row.overflow != SideTable<[JSValue]>.none { overflowSlots.remove(row.overflow) }
    if row.elements != SideTable<ElementStore>.none { elementStores.remove(row.elements) }
    if row.callable != SideTable<CallableSlots>.none { callables.remove(row.callable) }
    hostData[index] = nil
    internalSlots[index] = nil
    if !arrayBuffers.isEmpty { arrayBuffers[index] = nil }
    if row.kind == .typedArray { typedArrays[index] = nil }
  }
}
