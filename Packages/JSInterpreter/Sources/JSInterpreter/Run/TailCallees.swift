import JSHeap

/// A call about to be made: the callee, `this`, and the arguments.
struct PendingCall {
  var callee: JSValue
  var this: JSValue
  var arguments: [JSValue]
}

/// What a tail call calls in the end, so that a bound function or a Proxy
/// in tail position lets the function behind it take the caller's frame
/// (ECMA-262 section 15.10).
extension JSRuntime {
  /// Follows bound functions to their targets, and proxies to their
  /// `apply` trap, or to their targets when they have none, until the
  /// callee is neither. Each step is what the callee's [[Call]] would do
  /// first: a bound function's prepends its bound arguments, and a proxy's
  /// checks it is not revoked and gets the trap.
  ///
  /// ECMA-262 sections 10.4.1.1 and 10.5.12:
  /// <https://tc39.es/ecma262/#sec-bound-function-exotic-objects-call-thisargument-argumentslist>
  mutating func tailCallee(_ pending: PendingCall) throws(JSThrow) -> PendingCall {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    var call = pending
    while true {
      switch heap.callableSlots(of: call.callee) {
      case .bound(let bound):
        call = PendingCall(
          callee: .object(bound.target), this: bound.boundThis,
          arguments: bound.boundArguments + call.arguments)
      case .host(let host) where host.function == closureNumber(.proxyCall):
        guard let proxy = call.callee.object else { return call }
        call = try proxyApplyCall(proxy, call)
        root(call)
      default:
        return call
      }
    }
  }

  /// A proxy's [[Call]] as the call it makes: its `apply` trap with the
  /// handler as `this` and the target, `this`, and an array of the
  /// arguments, or its target with the same `this` and arguments.
  private mutating func proxyApplyCall(_ proxy: JSObject, _ call: PendingCall)
    throws(JSThrow) -> PendingCall
  {
    try withProxyTrap(proxy, "apply") { runtime, proxyTrap throws(JSThrow) in
      guard let trap = proxyTrap.trap else {
        return PendingCall(
          callee: .object(proxyTrap.target), this: call.this, arguments: call.arguments)
      }
      let argumentArray = try runtime.arrayFromList(call.arguments)
      return PendingCall(
        callee: trap, this: .object(proxyTrap.handler),
        arguments: [.object(proxyTrap.target), call.this, argumentArray])
    }
  }

  /// Keeps the call's values alive while the next proxy's trap runs.
  private mutating func root(_ call: PendingCall) {
    _ = heap.root(call.callee)
    _ = heap.root(call.this)
    for argument in call.arguments { _ = heap.root(argument) }
  }
}
