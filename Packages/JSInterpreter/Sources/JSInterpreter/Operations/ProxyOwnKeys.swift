import JSHeap
import JSNumerics

/// A proxy's [[OwnPropertyKeys]].
extension JSRuntime {
  /// The keys the trap lists must include every non-configurable key of the
  /// target, and for a non-extensible target be exactly its keys.
  ///
  /// ECMA-262 section 10.5.11: <https://tc39.es/ecma262/#sec-proxy-object-internal-methods-and-internal-slots-ownpropertykeys>
  mutating func proxyOwnPropertyKeys(_ proxy: JSObject) throws(JSThrow) -> [PropertyKey] {
    if let handler = namespaceHandler(proxy) {
      return try namespaceOwnPropertyKeys(proxy, handler)
    }
    return try withProxyTrap(proxy, "ownKeys") { runtime, proxyTrap throws(JSThrow) in
      let target = proxyTrap.target
      guard let trap = proxyTrap.trap else { return try runtime.ownPropertyKeys(target) }
      let keys = try runtime.trapKeys(runtime.callTrap(trap, proxyTrap, []))
      let extensible = try runtime.isExtensible(target)
      var configurable: [PropertyKey] = []
      var nonconfigurable: [PropertyKey] = []
      for key in try runtime.ownPropertyKeys(target) {
        if try runtime.getOwnProperty(target, key)?.configurable == false {
          nonconfigurable.append(key)
        } else {
          configurable.append(key)
        }
      }
      if extensible, nonconfigurable.isEmpty { return keys }
      var unchecked = Set(keys)
      for key in nonconfigurable where unchecked.remove(key) == nil {
        throw runtime.proxyInvariantError("ownKeys", "the trap left out a non-configurable key")
      }
      if extensible { return keys }
      for key in configurable where unchecked.remove(key) == nil {
        throw runtime.proxyInvariantError(
          "ownKeys", "the trap left out a key of a non-extensible target")
      }
      guard unchecked.isEmpty else {
        throw runtime.proxyInvariantError(
          "ownKeys", "the trap added a key to a non-extensible target")
      }
      return keys
    }
  }

  /// CreateListFromArrayLike ( trapResultArray, property-key ), and the
  /// check for duplicates. The keys are kept alive until the job ends
  /// (AddToKeptObjects of an array of them), since a caller may run user
  /// code while it walks them and nothing else may hold a key the trap
  /// made.
  private mutating func trapKeys(_ result: JSValue) throws(JSThrow) -> [PropertyKey] {
    guard let list = result.object else {
      throw proxyInvariantError("ownKeys", "the trap returned something that is not an object")
    }
    let length = toLength(try toNumber(get(list, keys.length, receiver: result)))
    var values: [JSValue] = []
    for index in 0..<length {
      try countStep()
      let value = try get(list, indexKey(index), receiver: result)
      guard value.isString || value.isSymbol else {
        throw proxyInvariantError("ownKeys", "the trap listed a key that is not a string or symbol")
      }
      _ = heap.root(value)
      values.append(value)
    }
    var propertyKeys: [PropertyKey] = []
    var seen: Set<PropertyKey> = []
    for value in values {
      let key = try toPropertyKey(value)
      guard seen.insert(key).inserted else {
        throw proxyInvariantError("ownKeys", "the trap listed a key twice")
      }
      propertyKeys.append(key)
    }
    addToKeptObjects(try arrayFromList(values))
    return propertyKeys
  }
}
