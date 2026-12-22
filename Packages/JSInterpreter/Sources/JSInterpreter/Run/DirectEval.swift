import JSBytecode
import JSHeap

/// Calls written `eval(...)`.
extension JSRuntime {
  /// A call that is a direct eval if its callee is %eval%. Until PerformEval
  /// with `direct` true exists (#2105), it is an ordinary call, a tail call
  /// in tail position.
  ///
  /// ECMA-262 section 13.3.6.1: <https://tc39.es/ecma262/#sec-function-calls-runtime-semantics-evaluation>
  mutating func directEval(
    _ destination: Register,
    _ first: Register,
    _ count: Int,
    _ site: DirectEvalSiteIndex,
    _ state: inout ExecutionState
  ) throws(JSThrow) {
    if codes[state.codeID].block.directEvalSites[Int(site.index)].isInTailPosition {
      try tailCall(destination, first, count, &state)
    } else {
      try call(destination, first, count, &state)
    }
  }
}
