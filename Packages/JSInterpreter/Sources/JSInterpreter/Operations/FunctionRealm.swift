import JSHeap

extension JSRuntime {
  /// GetFunctionRealm ( obj ): the number of the realm a function object
  /// was made in. A bound function's is its target's, followed with a loop;
  /// any other object's is the running realm's.
  ///
  /// It throws only for a revoked Proxy, whose step belongs in this loop
  /// once Proxy exists: a proxy's realm is its [[ProxyTarget]]'s.
  ///
  /// ECMA-262 section 7.3.24: <https://tc39.es/ecma262/#sec-getfunctionrealm>
  mutating func functionRealm(of object: JSObject) throws(JSThrow) -> Int {
    var current = object
    while let slots = heap.callableSlots(of: .object(current)) {
      switch slots {
      case .function(let function): return Int(function.realm)
      case .host(let host): return Int(host.realm)
      case .bound(let bound): current = bound.target
      }
    }
    return currentRealmIndex
  }
}
