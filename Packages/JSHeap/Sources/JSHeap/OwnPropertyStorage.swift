/// An object's own properties as stored, whatever their key: array indices in
/// the element store, an array's `length` in its element store too, and
/// everything else as named properties.
///
/// These are the primitive operations the internal methods are made of. They
/// enforce no invariant of the language; the internal methods do.
extension JSHeap {
  func ownProperty(of object: JSObject, _ key: PropertyKey) -> OwnProperty? {
    if let index = typedArrayIndex(object, key) {
      // A typed array's [[GetOwnProperty]] (10.4.5.1): an element is a
      // writable, enumerable, configurable data property, or only an
      // enumerable one over an immutable buffer.
      guard isValidIntegerIndex(object, index) else { return nil }
      let attributes: PropertyAttributes =
        isBackedByImmutableBuffer(object) ? [.enumerable] : [.writable, .enumerable, .configurable]
      return OwnProperty(attributes: attributes, value: typedArrayElement(object, at: index))
    }
    if let index = key.arrayIndex {
      let elements = objects[object.index].elements
      guard elements != SideTable<ElementStore>.none, var property = elementStores[elements][index]
      else { return nil }
      // A mapped arguments object's index (10.4.4.1): the parameter's value.
      if let mapped = mappedSlot(object, index) {
        property.value = environmentSlot(mapped.slot, of: mapped.environment)
      }
      return property
    }
    if key == lengthKey, isArray(object) {
      let store = elementStores[objects[object.index].elements]
      let attributes: PropertyAttributes = store.lengthWritable ? [.writable] : []
      return OwnProperty(attributes: attributes, value: .number(Double(store.length)))
    }
    return namedProperty(of: object, key)
  }

  /// Adds a property the object does not have.
  mutating func addOwnProperty(_ property: OwnProperty, to object: JSObject, _ key: PropertyKey) {
    if let index = key.arrayIndex {
      setElement(property, of: object, at: index)
    } else {
      addNamedProperty(property, to: object, key)
    }
  }

  /// Replaces a property the object has. An array's `length` must already
  /// have been validated by ArraySetLength: an integer from 0 to 2^32 − 1.
  mutating func replaceOwnProperty(_ property: OwnProperty, of object: JSObject, _ key: PropertyKey)
  {
    if let index = key.arrayIndex {
      setElement(property, of: object, at: index)
      if !property.isAccessor, let mapped = mappedSlot(object, index) {
        setEnvironmentSlot(mapped.slot, of: mapped.environment, to: property.value)
      }
    } else if key == lengthKey, isArray(object) {
      let elements = objects[object.index].elements
      elementStores[elements].length = UInt32(property.value.number ?? 0)
      elementStores[elements].lengthWritable = property.attributes.contains(.writable)
    } else {
      replaceNamedProperty(property, of: object, key)
    }
  }

  mutating func removeOwnProperty(of object: JSObject, _ key: PropertyKey) {
    if let index = key.arrayIndex {
      let elements = objects[object.index].elements
      if elements != SideTable<ElementStore>.none { elementStores[elements].remove(index) }
    } else {
      removeNamedProperty(of: object, key)
    }
  }

  /// The element store of the object, made empty if it has none yet.
  mutating func elementStore(of object: JSObject) -> UInt32 {
    let elements = objects[object.index].elements
    if elements != SideTable<ElementStore>.none { return elements }
    let made = elementStores.insert(ElementStore())
    objects[object.index].elements = made
    return made
  }

  /// The object's array indices in ascending order.
  func elementIndices(of object: JSObject) -> [UInt32] {
    let elements = objects[object.index].elements
    return elements == SideTable<ElementStore>.none ? [] : elementStores[elements].indices
  }

  private mutating func setElement(_ property: OwnProperty, of object: JSObject, at index: UInt32) {
    writeBarrier(object, storing: property.value)
    writeBarrier(object, storing: property.setter)
    let elements = elementStore(of: object)
    elementStores[elements].set(property, at: index)
  }
}
