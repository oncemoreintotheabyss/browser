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
      elementStores[row.elements].appendReferencedValues(to: &worklist)
    }
    if row.callable != SideTable<CallableSlots>.none {
      callables[row.callable].appendReferencedValues(to: &worklist)
    }
    appendExoticReferences(of: object, row.kind, to: &worklist)
    if objects[object.index].hasInternalSlots, let slots = internalSlots[object.index] {
      worklist.append(contentsOf: slots.values)
      worklist.append(contentsOf: slots.weakCells.map(\.heldValue))
      worklist.append(contentsOf: slots.finalized)
    }
  }

  /// What an exotic object's own side table refers to: a typed array's
  /// buffer, a proxy's target and handler, a mapped arguments object's
  /// environment.
  private func appendExoticReferences(
    of object: JSObject,
    _ kind: ObjectKind,
    to worklist: inout [JSValue]
  ) {
    if kind == .typedArray, let view = typedArrays[object.index] {
      worklist.append(.object(view.buffer))
    }
    if kind.isProxy, let proxy = proxies[object.index] {
      if let target = proxy.target { worklist.append(.object(target)) }
      if let handler = proxy.handler { worklist.append(.object(handler)) }
    }
    if kind == .mappedArguments, let map = parameterMaps[object.index] {
      worklist.append(.object(map.environment))
    }
  }

  /// Frees the side-table entries and host data of an object being swept,
  /// which `holdsSideTables` says it has. An ArrayBuffer's data is not
  /// marked in its row, so `releaseDeadArrayBuffers` frees it.
  mutating func releaseSideTables(of row: ObjectRow, index: UInt32) {
    if row.isDictionaryMode { dictionaries.remove(row.dictionary) }
    if row.overflow != SideTable<[JSValue]>.none { overflowSlots.remove(row.overflow) }
    if row.elements != SideTable<ElementStore>.none { elementStores.remove(row.elements) }
    if row.callable != SideTable<CallableSlots>.none { callables.remove(row.callable) }
    if row.hasHostData { hostData[index] = nil }
    if row.hasInternalSlots { internalSlots[index] = nil }
    if row.kind == .typedArray { typedArrays[index] = nil }
    if row.kind.isProxy { proxies[index] = nil }
    if row.kind == .mappedArguments { parameterMaps[index] = nil }
  }

  /// Frees the data of every ArrayBuffer the sweep freed.
  mutating func releaseDeadArrayBuffers() {
    guard !arrayBuffers.isEmpty else { return }
    arrayBuffers = arrayBuffers.filter { objects.isLive($0.key) }
  }
}

extension ObjectRow {
  /// Whether the object has an entry in a side table for a sweep to free.
  /// Most dead objects have none: a plain object with a few properties
  /// keeps them all in its row.
  var holdsSideTables: Bool {
    isDictionaryMode || overflow != SideTable<[JSValue]>.none
      || elements != SideTable<ElementStore>.none || callable != SideTable<CallableSlots>.none
      || hasHostData || hasInternalSlots || kind == .typedArray || kind.isProxy
      || kind == .mappedArguments
  }
}
