/// The internal slots of a built-in object, such as [[BooleanData]],
/// [[ErrorData]], [[MapData]], or [[WeakRefTarget]]: values the heap stores
/// and traces but does not interpret. The interpreter numbers the kinds and
/// decides what each value means.
///
/// Values in `values`, the held values of `weakCells`, and `finalized` live
/// as long as the object. The keys of `ephemerons`, and the targets and
/// unregister tokens of `weakCells`, do not keep anything alive.
///
/// ECMA-262 section 6.1.7.2: <https://tc39.es/ecma262/#sec-object-internal-methods-and-internal-slots>
public struct InternalSlots: Sendable {
  /// Which built-in's slots these are, numbered by the interpreter.
  public var kind: UInt8
  /// The slots' values, such as a wrapper's primitive or a Map's entries.
  public var values: [JSValue]
  /// Where each key is in `values`, for a Map or a Set. Not traced: every
  /// key must also be in `values`.
  public var positions: [JSValue: Int] = [:]
  /// Ephemerons, for WeakMap, WeakSet, and WeakRef: an entry's value is
  /// alive only while its key is, and a collection removes the entries
  /// whose keys died.
  ///
  /// ECMA-262 section 9.10.3: <https://tc39.es/ecma262/#sec-liveness>
  public var ephemerons: [JSValue: JSValue] = [:]
  /// A FinalizationRegistry's [[Cells]].
  public var weakCells: [WeakCell] = []
  /// The held values of cells whose targets died, oldest first, for the
  /// interpreter to take out and pass to the cleanup callback.
  public var finalized: [JSValue] = []

  public init(kind: UInt8, values: [JSValue] = []) {
    self.kind = kind
    self.values = values
  }
}

/// A Record of a FinalizationRegistry's [[Cells]] list: its target and
/// unregister token are weak, its held value is strong. When a collection
/// finds the target dead, the cell leaves `weakCells` and its held value
/// joins `finalized`; a dead unregister token becomes `undefined`.
///
/// ECMA-262 section 26.2: <https://tc39.es/ecma262/#sec-finalization-registry-objects>
public struct WeakCell: Sendable {
  public var target: JSValue
  public var heldValue: JSValue
  public var unregisterToken: JSValue

  public init(target: JSValue, heldValue: JSValue, unregisterToken: JSValue) {
    self.target = target
    self.heldValue = heldValue
    self.unregisterToken = unregisterToken
  }
}

extension JSHeap {
  /// The object's internal slots, or nil if it has none.
  public func internalSlots(of object: JSObject) -> InternalSlots? {
    guard objects[object.index].hasInternalSlots else { return nil }
    return internalSlots[object.index]
  }

  public mutating func setInternalSlots(_ slots: InternalSlots?, of object: JSObject) {
    precondition(objects.isLive(object.index), "Internal slots for a dead object")
    internalSlots[object.index] = slots
    objects[object.index].hasInternalSlots = slots != nil
  }

  /// Changes the object's internal slots in place, without copying them, and
  /// returns what `body` returns; nil if the object has none.
  public mutating func withInternalSlots<Result, Failure: Error>(
    of object: JSObject,
    _ body: (inout InternalSlots) throws(Failure) -> Result
  ) throws(Failure) -> Result? {
    guard objects[object.index].hasInternalSlots else { return nil }
    return try body(&internalSlots[object.index]!)
  }
}
