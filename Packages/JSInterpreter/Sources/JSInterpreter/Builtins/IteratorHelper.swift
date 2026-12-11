import JSHeap

/// Which iterator helper an Iterator Helper object runs.
enum IteratorHelperKind: Int {
  case chunks
  case concat
  case drop
  case filter
  case flatMap
  case map
  case take
  /// windows with `undersized` "only-full".
  case windows
  /// windows with `undersized` "allow-partial".
  case windowsAllowingPartial
  case zip
  case zipKeyed
}

/// [[GeneratorState]] of an Iterator Helper object.
enum IteratorHelperState: Int {
  case suspendedStart
  case suspendedYield
  case executing
  case completed
}

/// The internal slots of an Iterator Helper object, as Swift values. The
/// specification writes each helper as an abstract closure suspended at a
/// Yield; here each is a step function over this record, which says where
/// the closure is.
struct IteratorHelperRecord {
  /// [[UnderlyingIterator]]: the iterator and its `next` method; undefined
  /// for `Iterator.concat`, which has none, and once chunks or windows has
  /// exhausted it.
  var iterator: JSValue
  var next: JSValue
  var kind: IteratorHelperKind
  /// The callback, the number still to take or drop, or the size of a
  /// chunk or window.
  var argument: JSValue
  /// The callback's counter, or the position in `sources` of concat's
  /// next iterable.
  var counter: Double
  var state: IteratorHelperState
  /// flatMap's or concat's inner iterator and its `next` method, while it
  /// is alive.
  var inner: JSValue = .undefined
  var innerNext: JSValue = .undefined
  /// concat's iterables, each an @@iterator method and then its object;
  /// the values of the chunk or window being gathered.
  var sources: [JSValue] = []

  init(iterator: JSValue, next: JSValue, kind: IteratorHelperKind, argument: JSValue) {
    self.iterator = iterator
    self.next = next
    self.kind = kind
    self.argument = argument
    counter = 0
    state = .suspendedStart
  }

  init?(_ slots: InternalSlots) {
    guard slots.kind == InternalSlotKind.iteratorHelper.rawValue,
      let kind = IteratorHelperKind(rawValue: Int(slots.values[2].number ?? -1)),
      let state = IteratorHelperState(rawValue: Int(slots.values[5].number ?? -1))
    else { return nil }
    iterator = slots.values[0]
    next = slots.values[1]
    self.kind = kind
    argument = slots.values[3]
    counter = slots.values[4].number ?? 0
    self.state = state
    inner = slots.values[6]
    innerNext = slots.values[7]
    sources = Array(slots.values.dropFirst(8))
  }

  var values: [JSValue] {
    [
      iterator, next, .number(Double(kind.rawValue)), argument, .number(counter),
      .number(Double(state.rawValue)), inner, innerNext,
    ] + sources
  }
}

/// %IteratorHelperPrototype% (ECMA-262 section 27.1.2.1).
extension JSRuntime {
  mutating func installIteratorHelperPrototype(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.iteratorPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.iteratorHelperPrototype] = prototype
    defineMethod(prototype, "next", 0, context, Self.iteratorHelperNext)
    defineMethod(prototype, "return", 0, context, Self.iteratorHelperReturn)
    defineToStringTag(prototype, "Iterator Helper")
  }

  /// A new Iterator Helper object (CreateIteratorFromClosure with
  /// %IteratorHelperPrototype%).
  mutating func makeIteratorHelper(_ record: IteratorHelperRecord) -> JSValue {
    let helper = makeObject(
      prototype: currentRealm[.iteratorHelperPrototype], slots: .iteratorHelper,
      values: record.values)
    return .object(helper)
  }

  /// %IteratorHelperPrototype%.next ( ): GeneratorResume.
  ///
  /// ECMA-262 section 27.1.2.1.1: <https://tc39.es/ecma262/#sec-%iteratorhelperprototype%.next>
  static func iteratorHelperNext(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (helper, record) = try runtime.validIteratorHelper(call, "next")
    if record.state == .completed {
      return .object(runtime.iteratorResult(.undefined, done: true))
    }
    var running = record
    running.state = .executing
    runtime.saveIteratorHelper(helper, running)
    do {
      let value = try runtime.stepIteratorHelper(helper, &running)
      running.state = value == nil ? .completed : .suspendedYield
      runtime.saveIteratorHelper(helper, running)
      return .object(runtime.iteratorResult(value ?? .undefined, done: value == nil))
    } catch {
      running.state = .completed
      runtime.saveIteratorHelper(helper, running)
      throw error
    }
  }

  /// %IteratorHelperPrototype%.return ( ): closes the underlying iterator
  /// unless the helper has finished (GeneratorResumeAbrupt with a return
  /// completion).
  ///
  /// ECMA-262 section 27.1.2.1.2: <https://tc39.es/ecma262/#sec-%iteratorhelperprototype%.return>
  static func iteratorHelperReturn(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (helper, record) = try runtime.validIteratorHelper(call, "return")
    var closing = record
    closing.state = .completed
    switch record.state {
    case .completed: break
    case .suspendedStart:
      runtime.saveIteratorHelper(helper, closing)
      try runtime.closeIteratorHelperSources(record)
    case .suspendedYield, .executing:
      var running = record
      running.state = .executing
      runtime.saveIteratorHelper(helper, running)
      defer { runtime.saveIteratorHelper(helper, closing) }
      try runtime.closeIteratorHelperSources(record)
    }
    return .object(runtime.iteratorResult(.undefined, done: true))
  }

  /// Closes the inner iterator, if it is alive, then the underlying
  /// iterator, if there is one: the return completion arriving at the
  /// helper's Yield, or `return` before the helper started.
  private mutating func closeIteratorHelperSources(_ record: IteratorHelperRecord) throws(JSThrow) {
    if record.kind == .zip || record.kind == .zipKeyed {
      try closeAll(Self.zipIterators(record.sources))
      return
    }
    if record.inner.isObject {
      do {
        try closeIterator(record.inner)
      } catch {
        if record.iterator.isObject { closeIteratorAfterThrow(record.iterator) }
        throw error
      }
    }
    if record.iterator.isObject { try closeIterator(record.iterator) }
  }

  /// GeneratorValidate: `this` must be an Iterator Helper that is not
  /// running.
  private mutating func validIteratorHelper(_ call: HostCall, _ method: String) throws(JSThrow)
    -> (JSObject, IteratorHelperRecord)
  {
    guard let helper = call.this.object, let slots = heap.internalSlots(of: helper),
      let record = IteratorHelperRecord(slots)
    else {
      throw makeError(.typeError, "\(method) called on an object that is not an Iterator Helper")
    }
    if record.state == .executing {
      throw makeError(.typeError, "Iterator Helper is already running")
    }
    return (helper, record)
  }

  mutating func saveIteratorHelper(_ helper: JSObject, _ record: IteratorHelperRecord) {
    heap.withInternalSlots(of: helper) { $0.values = record.values }
  }
}
