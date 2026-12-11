import JSHeap

/// How Iterator.zip and zipKeyed end when their iterators differ in length.
enum ZipMode: Int {
  case longest
  case shortest
  case strict
}

/// Iterator.zip and Iterator.zipKeyed, from the joint-iteration proposal:
/// Iterator Helpers that step several iterators together. Each iterator is
/// an entry of four values in the helper's `sources`: the iterator (null
/// once it is no longer open), its `next` method, its padding, and its key.
///
/// Proposal: <https://tc39.es/proposal-joint-iteration/>
extension JSRuntime {
  mutating func installIteratorZip(_ iterator: JSObject, _ context: RealmContext) {
    defineMethod(iterator, "zip", 1, context, Self.iteratorZip)
    defineMethod(iterator, "zipKeyed", 1, context, Self.iteratorZipKeyed)
  }

  /// Iterator.zip ( iterables [ , options ] ).
  static func iteratorZip(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let iterables = runtime.argument(call, 0)
    guard iterables.isObject else {
      throw runtime.makeError(.typeError, "Iterator.zip: the iterables are not an object")
    }
    let (mode, paddingOption) = try runtime.zipOptions(runtime.argument(call, 1))
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(paddingOption)
    let (input, inputNext) = try runtime.iteratorAndNext(of: iterables)
    _ = runtime.heap.root(input)
    _ = runtime.heap.root(inputNext)
    var entries: [JSValue] = []
    while true {
      try runtime.countStep()
      let value: JSValue?
      do {
        value = try runtime.iteratorStepValue(input, next: inputNext)
      } catch {
        throw runtime.closeAllAfterThrow(zipIterators(entries), error)
      }
      guard let value else { break }
      do {
        let (iterator, next) = try runtime.iteratorFlattenable(value, iteratingStrings: false)
        _ = runtime.heap.root(iterator)
        _ = runtime.heap.root(next)
        entries += [iterator, next, .undefined, .undefined]
      } catch {
        throw runtime.closeAllAfterThrow([input] + zipIterators(entries), error)
      }
    }
    if mode == .longest, !paddingOption.isUndefined {
      try runtime.zipPaddingFromIterable(paddingOption, &entries)
    }
    return runtime.makeZip(.zip, mode, entries)
  }

  /// zip's padding: the values of the padding iterable in turn, then
  /// undefined; the padding iterator is closed if it has more.
  private mutating func zipPaddingFromIterable(_ padding: JSValue, _ entries: inout [JSValue])
    throws(JSThrow)
  {
    let iterators = Self.zipIterators(entries)
    var paddingIterator: (JSValue, JSValue)
    do {
      paddingIterator = try iteratorAndNext(of: padding)
    } catch {
      throw closeAllAfterThrow(iterators, error)
    }
    _ = heap.root(paddingIterator.0)
    _ = heap.root(paddingIterator.1)
    var isUsingIterator = true
    for position in stride(from: 2, to: entries.count, by: 4) where isUsingIterator {
      do {
        let value = try iteratorStepValue(paddingIterator.0, next: paddingIterator.1)
        isUsingIterator = value != nil
        if let value {
          _ = heap.root(value)
          entries[position] = value
        }
      } catch {
        throw closeAllAfterThrow(iterators, error)
      }
    }
    guard isUsingIterator else { return }
    do {
      try closeIterator(paddingIterator.0)
    } catch {
      throw closeAllAfterThrow(iterators, error)
    }
  }

  /// GetOptionsObject, then the `mode` (a string, not coerced) and, for
  /// "longest", the `padding`, which must be an object if present.
  mutating func zipOptions(_ options: JSValue) throws(JSThrow) -> (ZipMode, JSValue) {
    guard options.isUndefined || options.isObject else {
      throw makeError(.typeError, "Iterator.zip: the options are not an object")
    }
    if options.isUndefined { return (.shortest, .undefined) }
    let modeValue = try getValue(options, heap.propertyKey("mode"))
    let mode: ZipMode
    switch modeValue.string.map({ heap.repairedSwiftString(of: $0) }) {
    case nil where modeValue.isUndefined, "shortest": mode = .shortest
    case "longest": mode = .longest
    case "strict": mode = .strict
    default:
      throw makeError(
        .typeError, "Iterator.zip: mode must be \"shortest\", \"longest\", or \"strict\"")
    }
    guard mode == .longest else { return (mode, .undefined) }
    let padding = try getValue(options, heap.propertyKey("padding"))
    guard padding.isUndefined || padding.isObject else {
      throw makeError(.typeError, "Iterator.zip: padding is not an object")
    }
    return (mode, padding)
  }

  /// A new zip or zipKeyed Iterator Helper over `entries`.
  mutating func makeZip(_ kind: IteratorHelperKind, _ mode: ZipMode, _ entries: [JSValue])
    -> JSValue
  {
    var record = IteratorHelperRecord(
      iterator: .undefined, next: .undefined, kind: kind, argument: .number(Double(mode.rawValue)))
    record.sources = entries
    return makeIteratorHelper(record)
  }

  /// The iterators of zip entries that are still open, in order.
  static func zipIterators(_ entries: [JSValue]) -> [JSValue] {
    stride(from: 0, to: entries.count, by: 4).map { entries[$0] }.filter(\.isObject)
  }

  /// IteratorCloseAll ( iters, completion ) for a throw completion: closes
  /// each iterator, last first, ignoring what `return` does, and returns
  /// the error to throw.
  mutating func closeAllAfterThrow(_ iterators: [JSValue], _ error: JSThrow) -> JSThrow {
    for iterator in iterators.reversed() { closeIteratorAfterThrow(iterator) }
    return error
  }

  /// IteratorCloseAll ( iters, completion ) for a normal or return
  /// completion: the first error from closing one is thrown after the rest
  /// are closed.
  mutating func closeAll(_ iterators: [JSValue]) throws(JSThrow) {
    var pending: JSThrow?
    for iterator in iterators.reversed() {
      if pending != nil {
        closeIteratorAfterThrow(iterator)
        continue
      }
      do {
        try closeIterator(iterator)
      } catch {
        pending = error
      }
    }
    if let pending { throw pending }
  }
}
