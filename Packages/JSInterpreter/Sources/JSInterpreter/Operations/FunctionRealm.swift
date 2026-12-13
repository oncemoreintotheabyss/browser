import JSHeap

extension JSRuntime {
  /// GetFunctionRealm ( obj ): the number of the realm a function object
  /// was made in. A bound function's is its target's and a proxy's its
  /// [[ProxyTarget]]'s, followed with a loop; any other object's is the
  /// running realm's. A revoked proxy has none: a TypeError.
  ///
  /// ECMA-262 section 7.3.24: <https://tc39.es/ecma262/#sec-getfunctionrealm>
  mutating func functionRealm(of object: JSObject) throws(JSThrow) -> Int {
    var current = object
    while true {
      if heap.isProxy(current) {
        current = try validateNonRevokedProxy(current, "GetFunctionRealm").target
        continue
      }
      switch heap.callableSlots(of: .object(current)) {
      case .function(let function): return Int(function.realm)
      case .host(let host): return Int(host.realm)
      case .bound(let bound): current = bound.target
      case nil: return currentRealmIndex
      }
    }
  }
}
