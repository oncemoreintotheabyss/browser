import JSHeap

/// What Map and Set share (ECMA-262 section 24): entries kept in insertion
/// order in the object's internal slots, found through a table of
/// canonical keys.
///
/// A Map's `values` are its keys and values alternating, a Set's are its
/// keys. A deleted entry becomes `.empty` in place, so an iterator's
/// position stays right while the collection changes under it.
extension JSRuntime {
  /// The key as the collection stores and finds it: -0 as +0 (as Map.set
  /// and Set.add normalize it), and a string as its atom, so that equal
  /// strings are one value. With that, SameValueZero is identity.
  mutating func canonicalKey(_ value: JSValue) -> JSValue {
    if let number = value.number, number == 0 { return .number(0) }
    if let string = value.string { return .string(heap.atomize(string)) }
    return value
  }

  /// `this` as a collection with internal slots of `kind`, or a TypeError.
  mutating func thisCollection(_ call: HostCall, _ kind: InternalSlotKind, _ method: String)
    throws(JSThrow) -> JSObject
  {
    guard let object = call.this.object, hasSlots(call.this, kind) else {
      throw makeError(.typeError, "\(method) called on an incompatible receiver")
    }
    return object
  }

  /// Where the entry for `key` starts in `values`, or nil.
  mutating func entryPosition(_ collection: JSObject, _ key: JSValue) -> Int? {
    let canonical = canonicalKey(key)
    return heap.internalSlots(of: collection)?.positions[canonical]
  }

  /// Appends an entry: a key, and for a Map its value.
  mutating func appendEntry(_ collection: JSObject, _ entry: [JSValue]) {
    let key = canonicalKey(entry[0])
    heap.withInternalSlots(of: collection) { slots in
      slots.positions[key] = slots.values.count
      slots.values.append(key)
      slots.values.append(contentsOf: entry.dropFirst())
    }
  }

  /// Empties the entry at `position` (its key, and a Map's value).
  mutating func removeEntry(_ collection: JSObject, at position: Int, width: Int) {
    heap.withInternalSlots(of: collection) { slots in
      slots.positions[slots.values[position]] = nil
      for offset in 0..<width { slots.values[position + offset] = .empty }
    }
  }

  /// Empties every entry, leaving their places so iterators continue past
  /// them to entries added later.
  mutating func removeAllEntries(_ collection: JSObject) {
    heap.withInternalSlots(of: collection) { slots in
      slots.positions = [:]
      for index in slots.values.indices { slots.values[index] = .empty }
    }
  }

  /// The number of live entries.
  func entryCount(_ collection: JSObject) -> Int {
    heap.internalSlots(of: collection)?.positions.count ?? 0
  }

  /// The live entry starting at or after `position`: where it starts and
  /// its values; nil past the end.
  func nextEntry(_ collection: JSObject, from position: Int, width: Int) -> (Int, [JSValue])? {
    guard let values = heap.internalSlots(of: collection)?.values else { return nil }
    var index = position
    while index < values.count {
      if !values[index].isEmpty { return (index, Array(values[index..<index + width])) }
      index += width
    }
    return nil
  }

  /// Calls `callback` for each live entry in order, including entries
  /// added while it runs: Map.prototype.forEach and Set.prototype.forEach.
  mutating func forEachCollectionEntry(
    _ collection: JSObject,
    width: Int,
    _ callback: JSValue,
    this thisArgument: JSValue
  ) throws(JSThrow) {
    var position = 0
    while let (index, entry) = nextEntry(collection, from: position, width: width) {
      try countStep()
      let value = width == 2 ? entry[1] : entry[0]
      _ = try callFunction(
        callback, this: thisArgument, arguments: [value, entry[0], .object(collection)])
      position = index + width
    }
  }

  /// The collection constructors' shared start: requires `new`, makes the
  /// object with empty internal slots from NewTarget's prototype.
  mutating func makeCollection(
    _ call: HostCall,
    _ kind: InternalSlotKind,
    _ name: String,
    default intrinsic: (Realm) -> JSObject
  ) throws(JSThrow) -> JSObject {
    if call.newTarget.isUndefined {
      throw makeError(.typeError, "Constructor \(name) requires 'new'")
    }
    let prototype = try self.prototype(from: call.newTarget, default: intrinsic)
    return makeObject(prototype: prototype, slots: kind)
  }
}
