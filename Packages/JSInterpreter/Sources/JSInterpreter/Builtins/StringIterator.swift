import JSHeap

/// String.prototype [ @@iterator ] and %StringIteratorPrototype% (ECMA-262
/// sections 22.1.3.36 and 22.1.5).
extension JSRuntime {
  mutating func installStringIterator(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.iteratorPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.stringIteratorPrototype = prototype
    defineMethod(prototype, "next", 0, context, Self.stringIteratorNext)
    defineToStringTag(prototype, "String Iterator")
    defineMethod(
      context.realm.stringPrototype, symbol: symbols.iterator, 0, context, Self.stringIterator)
  }

  /// String.prototype [ @@iterator ] ( ).
  static func stringIterator(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if call.this.isNullish {
      throw runtime.makeError(
        .typeError, "String.prototype[Symbol.iterator] called on null or undefined")
    }
    let string = JSValue.string(try runtime.toString(call.this))
    let iterator = runtime.makeObject(
      prototype: runtime.currentRealm.stringIteratorPrototype, slots: .stringIterator,
      values: [string, .number(0)])
    return .object(iterator)
  }

  /// %StringIteratorPrototype%.next ( ): the next code point.
  static func stringIteratorNext(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let iterator = call.this.object, runtime.hasSlots(call.this, .stringIterator),
      let slots = runtime.heap.internalSlots(of: iterator)
    else {
      throw runtime.makeError(.typeError, "String Iterator next called on an incompatible receiver")
    }
    guard let string = slots.values[0].string else {
      return .object(runtime.iteratorResult(.undefined, done: true))
    }
    let units = runtime.heap.codeUnits(of: string)
    let position = Int(slots.values[1].number ?? 0)
    guard position < units.count else {
      runtime.heap.withInternalSlots(of: iterator) { $0.values[0] = .undefined }
      return .object(runtime.iteratorResult(.undefined, done: true))
    }
    let count = codePoint(in: units, at: position).count
    runtime.heap.withInternalSlots(of: iterator) {
      $0.values[1] = .number(Double(position + count))
    }
    let value = runtime.stringValue(units[position..<position + count])
    return .object(runtime.iteratorResult(value, done: false))
  }
}
