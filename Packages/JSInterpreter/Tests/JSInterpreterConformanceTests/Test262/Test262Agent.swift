import Foundation
import JSHeap
import JSInterpreter

/// test262's `$262.agent` (INTERPRETING.md) for the main agent: `start`,
/// which runs a script in an agent on a thread of its own
/// (`Test262AgentThread`), `broadcast`, which sends the agents a
/// SharedArrayBuffer's block, `getReport`, `sleep`, and `monotonicNow`.
/// With them comes a global `setTimeout` on the runtime's timeout jobs,
/// which `atomicsHelper.js` uses for `$262.agent.setTimeout`, and the loop
/// that runs those jobs as they fall due.
enum Test262Agent {
  /// The origin of `monotonicNow`.
  private static let origin = ContinuousClock.now

  /// How long a run may go on running timeout jobs after its script ends.
  static let timeoutJobLimit = Duration.seconds(2)

  /// How often the loop looks for `Atomics.waitAsync` promises another
  /// agent settled while it has no timeout job due sooner.
  private static let pollInterval = Duration.milliseconds(1)

  /// Defines `$262.agent` on `host`, for the agents of `group`, and
  /// `setTimeout` on the global object.
  static func install(
    on host: JSObject, in runtime: inout JSRuntime, realm: Int, group: Test262AgentGroup
  ) {
    let agent = runtime.makePlainObject(realm: realm)
    runtime.defineProperty("agent", .object(agent), on: host)
    defineClock(on: agent, in: &runtime, realm: realm)
    runtime.defineFunction("start", length: 1, on: agent, realm: realm) {
      runtime, call throws(JSThrow) in
      let source = try runtime.string(of: runtime.argument(call, 0))
      guard group.start(source) else {
        throw runtime.makeError(.error, "$262.agent.start: the agent did not start")
      }
      return .undefined
    }
    runtime.defineFunction("broadcast", length: 2, on: agent, realm: realm) {
      runtime, call throws(JSThrow) in
      try broadcast(&runtime, call, group: group)
    }
    runtime.defineFunction("getReport", length: 0, on: agent, realm: realm) {
      runtime, _ throws(JSThrow) in
      switch group.takeReport() {
      case .message(let message): return .string(runtime.heap.makeString(message))
      case .none: return .null
      case .silence(let reason): throw runtime.makeError(.error, "$262.agent.getReport: \(reason)")
      }
    }
    let global = runtime.globalObject(realm: realm)
    runtime.defineFunction("setTimeout", length: 2, on: global, realm: realm) {
      runtime, call throws(JSThrow) in
      let delay = runtime.argument(call, 1).number ?? 0
      runtime.enqueueTimeout(runtime.argument(call, 0), afterMilliseconds: delay.isNaN ? 0 : delay)
      return .undefined
    }
  }

  /// Defines `monotonicNow` and `sleep`, which every agent has.
  static func defineClock(on agent: JSObject, in runtime: inout JSRuntime, realm: Int) {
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
  }

  /// `$262.agent.broadcast(sab, number)`: sends the buffer's block to every
  /// agent waiting for it, and returns once they all took it.
  private static func broadcast(
    _ runtime: inout JSRuntime, _ call: HostCall, group: Test262AgentGroup
  )
    throws(JSThrow) -> JSValue
  {
    guard let buffer = runtime.argument(call, 0).object,
      let data = runtime.heap.arrayBufferData(of: buffer), let block = data.sharedBlock
    else {
      throw runtime.makeError(.typeError, "$262.agent.broadcast takes a SharedArrayBuffer")
    }
    let message = Test262AgentGroup.Broadcast(
      block: block, maxByteLength: data.maxByteLength, number: runtime.argument(call, 1).number)
    guard group.send(message) else {
      throw runtime.makeError(.error, "$262.agent.broadcast: an agent did not take it")
    }
    return .undefined
  }

  /// Runs the timeout jobs the test queued as they fall due, each time
  /// followed by the promise jobs they queued, until none is left or the
  /// next is past `limit` from now. While an `Atomics.waitAsync` promise
  /// waits, it looks every `pollInterval` for one another agent notified.
  static func runTimeoutJobs(_ runtime: inout JSRuntime, for limit: Duration = timeoutJobLimit)
    throws(JSThrow)
  {
    let giveUp = ContinuousClock.now + limit
    while let deadline = nextDeadline(of: runtime), deadline <= giveUp {
      let wait = deadline - ContinuousClock.now
      if wait > .zero { Thread.sleep(forTimeInterval: milliseconds(wait) / 1000) }
      try runtime.runDueTimeoutJobs()
      try runtime.runPendingJobs()
    }
  }

  /// When the loop should next run the timeout jobs: when the next falls
  /// due, or sooner while a waiter may be notified.
  private static func nextDeadline(of runtime: borrowing JSRuntime) -> ContinuousClock.Instant? {
    let poll = runtime.isWaitingAsync ? ContinuousClock.now + pollInterval : nil
    switch (runtime.nextTimeoutDeadline, poll) {
    case (let deadline?, let poll?): return min(deadline, poll)
    case (let deadline?, nil): return deadline
    case (nil, let poll): return poll
    }
  }

  private static func milliseconds(_ duration: Duration) -> Double {
    let (seconds, attoseconds) = duration.components
    return Double(seconds) * 1000 + Double(attoseconds) / 1e15
  }
}
