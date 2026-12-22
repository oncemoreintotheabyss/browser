import Foundation
import JSHeap
import JSInterpreter

/// The parts of test262's `$262.agent` (INTERPRETING.md) one agent can
/// give: `monotonicNow`, `sleep`, and a `getReport` with nothing to
/// report, which `atomicsHelper.js` needs. With them comes a global
/// `setTimeout` on the runtime's timeout jobs, which `atomicsHelper.js`
/// uses for `$262.agent.setTimeout`, and the loop that runs those jobs as
/// they fall due. Starting other agents is #870.
enum Test262Agent {
  /// The origin of `monotonicNow`.
  private static let origin = ContinuousClock.now

  /// How long a run may go on running timeout jobs after its script ends.
  private static let timeoutJobLimit = Duration.seconds(2)

  /// Defines `$262.agent` on `host` and `setTimeout` on the global object.
  static func install(on host: JSObject, in runtime: inout JSRuntime, realm: Int) {
    let agent = runtime.makePlainObject(realm: realm)
    runtime.defineProperty("agent", .object(agent), on: host)
    runtime.defineFunction("monotonicNow", length: 0, on: agent, realm: realm) {
      _, _ throws(JSThrow) in
      .number(milliseconds(ContinuousClock.now - origin))
    }
    runtime.defineFunction("sleep", length: 1, on: agent, realm: realm) {
      runtime, call throws(JSThrow) in
      let delay = runtime.argument(call, 0).number ?? 0
      Thread.sleep(forTimeInterval: max(delay, 0) / 1000)
      return .undefined
    }
    runtime.defineFunction("getReport", length: 0, on: agent, realm: realm) {
      _, _ throws(JSThrow) in .null
    }
    let global = runtime.globalObject(realm: realm)
    runtime.defineFunction("setTimeout", length: 2, on: global, realm: realm) {
      runtime, call throws(JSThrow) in
      let delay = runtime.argument(call, 1).number ?? 0
      runtime.enqueueTimeout(runtime.argument(call, 0), afterMilliseconds: delay.isNaN ? 0 : delay)
      return .undefined
    }
  }

  /// Runs the timeout jobs the test queued as they fall due, each time
  /// followed by the promise jobs they queued, until none is left or the
  /// next is past the limit.
  static func runTimeoutJobs(_ runtime: inout JSRuntime) throws(JSThrow) {
    let giveUp = ContinuousClock.now + timeoutJobLimit
    while let deadline = runtime.nextTimeoutDeadline, deadline <= giveUp {
      let wait = deadline - ContinuousClock.now
      if wait > .zero { Thread.sleep(forTimeInterval: milliseconds(wait) / 1000) }
      try runtime.runDueTimeoutJobs()
      try runtime.runPendingJobs()
    }
  }

  private static func milliseconds(_ duration: Duration) -> Double {
    let (seconds, attoseconds) = duration.components
    return Double(seconds) * 1000 + Double(attoseconds) / 1e15
  }
}
