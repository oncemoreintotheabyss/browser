/// A shape, named for inline caches. Two objects with the same `ShapeID`
/// have every named property in the same slot with the same attributes.
public struct ShapeID: Hashable, Sendable, BitwiseCopyable {
  let index: UInt32

  /// The shape of a cached property of an object in dictionary mode, which
  /// no object's `shapeID(of:)` answers.
  static let dictionaryMode = Self(index: .max)
}

/// Where an own data property was found in an object: what an interpreter
/// caches at a property-access site.
///
/// The validity rule, for an object of some shape: for any object whose
/// `shapeID(of:)` equals `shape`, the property with the cached key is an own
/// data property in `slot`, and is writable if `isWritable` says so. That
/// holds because shapes are immutable and never reused; an object that loses
/// the property, or whose property changes attributes or becomes an accessor,
/// changes shape (to dictionary mode, whose shape is nil and never matches).
///
/// For an object in dictionary mode, such as a global object with many
/// properties, `shape` is `ShapeID.dictionaryMode` and `slot` the key's
/// position in the object's dictionary, which stays the same until the
/// dictionary compacts. A hit finds the cached key at that position in any
/// object in dictionary mode, and checks its attributes then, so
/// `isWritable` only says whether it was writable when cached.
///
/// Neither says anything about the prototype chain, and needs to say
/// nothing: an own property is found before any inherited one, for [[Get]]
/// and for [[Set]] alike.
///
/// A property found on a prototype (`cacheableInheritedProperty`) adds an
/// `Inheritance`, and the rules above then apply to the prototype holding
/// it. Such an entry is never writable: [[Set]] would make an own property.
///
/// An accessor found on a prototype (`cacheableInheritedAccessor`) is an
/// entry with `isAccessor`, read with `cachedGetter`: the same rules hold,
/// with the getter in the slot where a data property keeps its value.
public struct CachedProperty: Hashable, Sendable, BitwiseCopyable {
  public let shape: ShapeID
  let slot: UInt32
  public let isWritable: Bool
  /// The key of a property of an object in dictionary mode; nil for one of
  /// an object of some shape.
  let dictionaryKey: PropertyKey?
  /// How the receiver reaches the prototype holding the property; nil for
  /// an own property.
  var inheritance: Inheritance?
  /// Whether the property is an accessor, whose getter `cachedGetter`
  /// gives; `cachedValue` misses on such an entry.
  public internal(set) var isAccessor = false
}

extension JSHeap {
  /// The object's shape, or nil in dictionary mode.
  public func shapeID(of object: JSObject) -> ShapeID? {
    shape(of: object).map(ShapeID.init(index:))
  }

  /// Where the object keeps `key`, if it is an own data property held in a
  /// shape or a dictionary: the entry for an inline cache. Nil for an index,
  /// an accessor, a missing property, or an array's `length`.
  public func cacheableProperty(_ object: JSObject, _ key: PropertyKey) -> CachedProperty? {
    cacheableOwnProperty(object, key, isAccessor: false)
  }

  /// Where the object keeps `key`, if it is an own property held in a shape
  /// or a dictionary, and an accessor exactly when `isAccessor` says so.
  func cacheableOwnProperty(_ object: JSObject, _ key: PropertyKey, isAccessor: Bool)
    -> CachedProperty?
  {
    guard key.arrayIndex == nil, objects[object.index].kind != .environment else { return nil }
    let dictionary = objects[object.index].dictionary
    if dictionary != SideTable<PropertyDictionary>.none {
      return cacheableDictionaryProperty(dictionaries[dictionary], key, isAccessor: isAccessor)
    }
    let shape = objects[object.index].shape
    guard let entry = shapes.entry(key, in: shape),
      entry.attributes.contains(.accessor) == isAccessor
    else { return nil }
    return CachedProperty(
      shape: ShapeID(index: shape), slot: UInt32(entry.slot),
      isWritable: entry.attributes.contains(.writable), dictionaryKey: nil,
      isAccessor: isAccessor)
  }

  private func cacheableDictionaryProperty(
    _ dictionary: PropertyDictionary, _ key: PropertyKey, isAccessor: Bool
  ) -> CachedProperty? {
    guard let position = dictionary.position(of: key),
      let property = dictionary.property(at: position, ifKeyIs: key),
      property.isAccessor == isAccessor
    else { return nil }
    return CachedProperty(
      shape: .dictionaryMode, slot: UInt32(position),
      isWritable: property.attributes.contains(.writable), dictionaryKey: key,
      isAccessor: isAccessor)
  }

  /// The cached property's value, or nil on a miss: the object's shape is
  /// not the cached one, or for a property of an object in dictionary mode,
  /// the object keeps no data property with the key at the cached position.
  /// For a property found on a prototype, a miss also when the receiver no
  /// longer inherits it from the same prototype. Always a miss for an
  /// accessor's entry.
  public func cachedValue(of receiver: JSObject, _ property: CachedProperty) -> JSValue? {
    guard !property.isAccessor else { return nil }
    return cachedSlot(of: receiver, property)
  }

  /// The cached accessor's getter, undefined if it has none, or nil on a
  /// miss, as for `cachedValue`. Always a miss for a data property's entry.
  public func cachedGetter(of receiver: JSObject, _ property: CachedProperty) -> JSValue? {
    guard property.isAccessor else { return nil }
    return cachedSlot(of: receiver, property)
  }

  /// What the entry's slot holds, the value or the getter, if it still
  /// names the property for this receiver.
  private func cachedSlot(of receiver: JSObject, _ property: CachedProperty) -> JSValue? {
    var object = receiver
    if let inheritance = property.inheritance {
      guard let holder = holder(of: receiver, inheritance) else { return nil }
      object = holder
    }
    if let key = property.dictionaryKey {
      return cachedDictionaryProperty(of: object, property, key)?.value
    }
    guard objects[object.index].shape == property.shape.index,
      !objects[object.index].isDictionaryMode
    else { return nil }
    let slot = Int(property.slot)
    if slot < ObjectRow.inlineSlotCount { return objects[object.index].slots[slot] }
    return overflowSlots[objects[object.index].overflow][slot - ObjectRow.inlineSlotCount]
  }

  /// Writes the cached property, which must have been writable when cached,
  /// and returns true; or returns false, writing nothing, on a miss, or if a
  /// property of an object in dictionary mode is no longer writable. A hit
  /// is exactly what [[Set]] does for an own writable data property of the
  /// receiver.
  public mutating func setCachedValue(
    _ value: JSValue,
    of object: JSObject,
    _ property: CachedProperty
  ) -> Bool {
    precondition(property.isWritable, "Wrote a read-only cached property")
    if let key = property.dictionaryKey {
      guard let found = cachedDictionaryProperty(of: object, property, key),
        found.attributes.contains(.writable)
      else { return false }
      writeBarrier(object, storing: value)
      dictionaries[objects[object.index].dictionary].setValue(value, at: Int(property.slot))
      return true
    }
    guard objects[object.index].shape == property.shape.index,
      !objects[object.index].isDictionaryMode
    else { return false }
    writeBarrier(object, storing: value)
    let slot = Int(property.slot)
    if slot < ObjectRow.inlineSlotCount {
      objects[object.index].slots[slot] = value
    } else {
      overflowSlots[objects[object.index].overflow][slot - ObjectRow.inlineSlotCount] = value
    }
    return true
  }

  /// The property a dictionary-mode entry names, if the object is in
  /// dictionary mode and keeps one of the entry's kind, data or accessor,
  /// with the key at the cached position.
  private func cachedDictionaryProperty(
    of object: JSObject, _ property: CachedProperty, _ key: PropertyKey
  ) -> OwnProperty? {
    let dictionary = objects[object.index].dictionary
    guard dictionary != SideTable<PropertyDictionary>.none,
      let found = dictionaries[dictionary].property(at: Int(property.slot), ifKeyIs: key),
      found.isAccessor == property.isAccessor
    else { return nil }
    return found
  }
}
