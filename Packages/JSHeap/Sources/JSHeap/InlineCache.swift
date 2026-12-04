/// A shape, named for inline caches. Two objects with the same `ShapeID`
/// have every named property in the same slot with the same attributes.
public struct ShapeID: Hashable, Sendable, BitwiseCopyable {
  let index: UInt32
}

/// Where an own data property was found in an object of some shape: what an
/// interpreter caches at a property-access site.
///
/// The validity rule: for any object whose `shapeID(of:)` equals `shape`,
/// the property with the cached key is an own data property in `slot`, and
/// is writable if `isWritable` says so. That holds because shapes are
/// immutable and never reused; an object that loses the property, or whose
/// property changes attributes or becomes an accessor, changes shape (to
/// dictionary mode, whose shape is nil and never matches). It says nothing
/// about the prototype chain, and needs to say nothing: an own property is
/// found before any inherited one, for [[Get]] and for [[Set]] alike.
public struct CachedProperty: Hashable, Sendable, BitwiseCopyable {
  public let shape: ShapeID
  let slot: UInt32
  public let isWritable: Bool
}

extension JSHeap {
  /// The object's shape, or nil in dictionary mode.
  public func shapeID(of object: JSObject) -> ShapeID? {
    shape(of: object).map(ShapeID.init(index:))
  }

  /// Where the object keeps `key`, if it is an own data property held in a
  /// shape: the entry for an inline cache. Nil for an index, an accessor, a
  /// missing property, an array's `length`, or an object in dictionary
  /// mode.
  public func cacheableProperty(_ object: JSObject, _ key: PropertyKey) -> CachedProperty? {
    guard key.arrayIndex == nil else { return nil }
    let row = objects[object.index]
    guard row.kind != .environment, !row.isDictionaryMode,
      let entry = shapes.entry(key, in: row.shape), !entry.attributes.contains(.accessor)
    else { return nil }
    return CachedProperty(
      shape: ShapeID(index: row.shape), slot: UInt32(entry.slot),
      isWritable: entry.attributes.contains(.writable))
  }

  /// The cached property's value, or nil if the object's shape is not the
  /// cached one (a miss).
  public func cachedValue(of object: JSObject, _ property: CachedProperty) -> JSValue? {
    let row = objects[object.index]
    guard row.shape == property.shape.index, !row.isDictionaryMode else { return nil }
    let slot = Int(property.slot)
    if slot < ObjectRow.inlineSlotCount { return row.slots[slot] }
    return overflowSlots[row.overflow][slot - ObjectRow.inlineSlotCount]
  }

  /// Writes the cached property, which must be writable, and returns true;
  /// or returns false, writing nothing, if the object's shape is not the
  /// cached one. A hit is exactly what [[Set]] does for an own writable data
  /// property of the receiver.
  public mutating func setCachedValue(
    _ value: JSValue,
    of object: JSObject,
    _ property: CachedProperty
  ) -> Bool {
    precondition(property.isWritable, "Wrote a read-only cached property")
    let row = objects[object.index]
    guard row.shape == property.shape.index, !row.isDictionaryMode else { return false }
    writeBarrier(object, storing: value)
    let slot = Int(property.slot)
    if slot < ObjectRow.inlineSlotCount {
      objects[object.index].slots[slot] = value
    } else {
      overflowSlots[row.overflow][slot - ObjectRow.inlineSlotCount] = value
    }
    return true
  }
}
