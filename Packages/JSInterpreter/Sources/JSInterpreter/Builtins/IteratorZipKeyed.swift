import JSHeap

/// Iterator.zipKeyed, from the joint-iteration proposal: zip over the
/// enumerable own properties of an object, yielding objects with the same
/// keys.
///
/// Proposal: <https://tc39.es/proposal-joint-iteration/>
extension JSRuntime {
  /// Iterator.zipKeyed ( iterables [ , options ] ).
  static func iteratorZipKeyed(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard let iterables = runtime.argument(call, 0).object else {
      throw runtime.makeError(.typeError, "Iterator.zipKeyed: the iterables are not an object")
    }
    let (mode, paddingOption) = try runtime.zipOptions(runtime.argument(call, 1))
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(paddingOption)
    var entries: [JSValue] = []
    for key in runtime.heap.ownPropertyKeys(iterables) {
      try runtime.countStep()
      guard runtime.heap.getOwnProperty(iterables, key)?.enumerable == true else { continue }
      do {
        let value = try runtime.get(iterables, key, receiver: .object(iterables))
        if value.isUndefined { continue }
        _ = runtime.heap.root(value)
        let (iterator, next) = try runtime.iteratorFlattenable(value, iteratingStrings: false)
        let keyValue = runtime.heap.value(of: key)
        _ = runtime.heap.root(iterator)
        _ = runtime.heap.root(next)
        _ = runtime.heap.root(keyValue)
        entries += [iterator, next, .undefined, keyValue]
      } catch {
        throw runtime.closeAllAfterThrow(zipIterators(entries), error)
      }
    }
    if mode == .longest, let padding = paddingOption.object {
      for position in stride(from: 2, to: entries.count, by: 4) {
        do {
          let key = try runtime.toPropertyKey(entries[position + 1])
          entries[position] = try runtime.get(padding, key, receiver: paddingOption)
          _ = runtime.heap.root(entries[position])
        } catch {
          throw runtime.closeAllAfterThrow(zipIterators(entries), error)
        }
      }
    }
    return runtime.makeZip(.zipKeyed, mode, entries)
  }
}
