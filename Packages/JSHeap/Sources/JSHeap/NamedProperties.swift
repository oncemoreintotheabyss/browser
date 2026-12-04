/// Storage for an object's named properties (keys that are not array
/// indices): slots described by a shape, or a dictionary.
///
/// These are the primitive operations the internal methods are made of. They
/// enforce no invariant of the language; the internal methods do.
extension JSHeap {
  func namedProperty(of object: JSObject, _ key: PropertyKey) -> OwnProperty? {
    let row = objects[object.index]
    if row.isDictionaryMode { return dictionaries[row.dictionary][key] }
    guard let entry = shapes.entry(key, in: row.shape) else { return nil }
    let value = slot(entry.slot, of: row)
    let setter = entry.attributes.contains(.accessor) ? slot(entry.slot + 1, of: row) : .undefined
    return OwnProperty(attributes: entry.attributes, value: value, setter: setter)
  }

  /// Adds a property the object does not have, after all the others.
  mutating func addNamedProperty(_ property: OwnProperty, to object: JSObject, _ key: PropertyKey) {
    let row = objects[object.index]
    if !row.isDictionaryMode, shapes.propertyCount(of: row.shape) >= ShapeTree.maximumProperties {
      convertToDictionaryMode(object)
    }
    if objects[object.index].isDictionaryMode {
      setDictionaryProperty(property, of: object, key)
      return
    }
    let shape = shapes.adding(key, property.attributes, to: row.shape)
    let entry = shapes.entry(key, in: shape) ?? ShapeEntry(attributes: [], slot: 0)
    reserveSlots(shapes.slotCount(of: shape), of: object)
    objects[object.index].shape = shape
    writeSlots(of: property, at: entry, of: object)
  }

  /// Replaces a property the object has, keeping its place in creation
  /// order. A change of attributes takes the object to dictionary mode.
  mutating func replaceNamedProperty(
    _ property: OwnProperty, of object: JSObject, _ key: PropertyKey
  ) {
    let row = objects[object.index]
    if !row.isDictionaryMode, let entry = shapes.entry(key, in: row.shape) {
      if entry.attributes == property.attributes {
        writeSlots(of: property, at: entry, of: object)
        return
      }
      convertToDictionaryMode(object)
    }
    setDictionaryProperty(property, of: object, key)
  }

  /// Removes a property. Deleting takes the object to dictionary mode.
  mutating func removeNamedProperty(of object: JSObject, _ key: PropertyKey) {
    if !objects[object.index].isDictionaryMode { convertToDictionaryMode(object) }
    dictionaries[objects[object.index].dictionary].remove(key)
  }

  /// The object's named keys in creation order.
  func namedKeys(of object: JSObject) -> [PropertyKey] {
    let row = objects[object.index]
    if row.isDictionaryMode { return dictionaries[row.dictionary].keys.compactMap { $0 } }
    return shapes.keys(of: row.shape)
  }

  /// The object's shape, or nil in dictionary mode. Two objects with the same
  /// shape keep every named property in the same slot.
  func shape(of object: JSObject) -> UInt32? {
    let row = objects[object.index]
    return row.isDictionaryMode ? nil : row.shape
  }

  private mutating func setDictionaryProperty(
    _ property: OwnProperty, of object: JSObject, _ key: PropertyKey
  ) {
    writeBarrier(object, storing: property.value)
    writeBarrier(object, storing: property.setter)
    dictionaries[objects[object.index].dictionary].set(property, for: key)
  }

  private mutating func convertToDictionaryMode(_ object: JSObject) {
    var dictionary = PropertyDictionary()
    for key in namedKeys(of: object) {
      if let property = namedProperty(of: object, key) { dictionary.set(property, for: key) }
    }
    let row = objects[object.index]
    if row.overflow != SideTable<[JSValue]>.none { overflowSlots.remove(row.overflow) }
    objects[object.index].overflow = SideTable<[JSValue]>.none
    objects[object.index].slots = InlineArray(repeating: .undefined)
    objects[object.index].shape = ShapeTree.emptyShape
    objects[object.index].dictionary = dictionaries.insert(dictionary)
  }

  private func slot(_ slot: Int, of row: ObjectRow) -> JSValue {
    if slot < ObjectRow.inlineSlotCount { return row.slots[slot] }
    return overflowSlots[row.overflow][slot - ObjectRow.inlineSlotCount]
  }

  private mutating func writeSlots(
    of property: OwnProperty, at entry: ShapeEntry, of object: JSObject
  ) {
    setSlot(entry.slot, of: object, to: property.value)
    if property.isAccessor { setSlot(entry.slot + 1, of: object, to: property.setter) }
  }

  private mutating func setSlot(_ slot: Int, of object: JSObject, to value: JSValue) {
    writeBarrier(object, storing: value)
    if slot < ObjectRow.inlineSlotCount {
      objects[object.index].slots[slot] = value
    } else {
      overflowSlots[objects[object.index].overflow][slot - ObjectRow.inlineSlotCount] = value
    }
  }

  private mutating func reserveSlots(_ count: Int, of object: JSObject) {
    let needed = count - ObjectRow.inlineSlotCount
    guard needed > 0 else { return }
    let overflow = objects[object.index].overflow
    if overflow == SideTable<[JSValue]>.none {
      objects[object.index].overflow = overflowSlots.insert(
        Array(repeating: .undefined, count: needed))
    } else if overflowSlots[overflow].count < needed {
      overflowSlots[overflow].append(
        contentsOf: repeatElement(.undefined, count: needed - overflowSlots[overflow].count))
    }
  }
}
