import JSHeap

/// %MapIteratorPrototype% and %SetIteratorPrototype% (ECMA-262 sections
/// 24.1.5 and 24.2.6), which walk a collection's entries by position.
extension JSRuntime {
  /// Makes the iterator prototype for Map or Set iterators, with `next`
  /// and its @@toStringTag.
  mutating func makeCollectionIteratorPrototype(
    _ kind: InternalSlotKind,
    tag: String,
    _ context: RealmContext
  ) -> JSObject {
    let prototype = heap.makeObject(prototype: context.realm.iteratorPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    defineMethod(prototype, "next", 0, context, Self.collectionIteratorNext(kind, tag: tag))
    defineToStringTag(prototype, tag)
    return prototype
  }

  /// CreateMapIterator and CreateSetIterator: `this` must be a collection
  /// of `collectionKind`.
  static func collectionIterator(
    _ collectionKind: InternalSlotKind,
    _ iteration: ArrayIterationKind
  ) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let isMap = collectionKind == .map
      let collection = try runtime.thisCollection(
        call, collectionKind, isMap ? "Map iterator" : "Set iterator")
      let realm = runtime.currentRealm
      let iterator = runtime.makeObject(
        prototype: realm[isMap ? .mapIteratorPrototype : .setIteratorPrototype],
        slots: isMap ? .mapIterator : .setIterator,
        values: [.object(collection), .number(0), .number(Double(iteration.rawValue))])
      return .object(iterator)
    }
  }

  /// %MapIteratorPrototype%.next and %SetIteratorPrototype%.next.
  static func collectionIteratorNext(_ kind: InternalSlotKind, tag: String) -> HostFunction {
    { runtime, call throws(JSThrow) in
      guard let iterator = call.this.object, runtime.hasSlots(call.this, kind),
        let slots = runtime.heap.internalSlots(of: iterator)
      else {
        throw runtime.makeError(.typeError, "\(tag) next called on an incompatible receiver")
      }
      let width = kind == .mapIterator ? 2 : 1
      guard let collection = slots.values[0].object,
        let (index, entry) = runtime.nextEntry(
          collection, from: Int(slots.values[1].number ?? 0), width: width)
      else {
        runtime.heap.withInternalSlots(of: iterator) { $0.values[0] = .undefined }
        return .object(runtime.iteratorResult(.undefined, done: true))
      }
      runtime.heap.withInternalSlots(of: iterator) { $0.values[1] = .number(Double(index + width)) }
      let value: JSValue
      switch ArrayIterationKind(rawValue: Int(slots.values[2].number ?? 1)) ?? .values {
      case .keys: value = entry[0]
      case .values: value = entry[width - 1]
      case .entries: value = try runtime.arrayFromList([entry[0], entry[width - 1]])
      }
      return .object(runtime.iteratorResult(value, done: false))
    }
  }
}
