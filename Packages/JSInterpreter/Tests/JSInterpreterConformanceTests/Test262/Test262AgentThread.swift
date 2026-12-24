import Foundation
import JSHeap
import JSInterpreter

/// One agent `$262.agent.start` started: a runtime of its own on its own
/// thread, whose `$262.agent` has `receiveBroadcast`, `report`, `leaving`,
/// `sleep`, and `monotonicNow` (INTERPRETING.md). It runs its script, waits
/// for the broadcast if the script asked for one, calls the script's
/// function with it, and runs the jobs that follow.
struct Test262AgentThread {
  let group: Test262AgentGroup

  /// The function the script gave `receiveBroadcast`.
  final class Listener {
    var callback: PersistentRoot?
  }

  func run(_ source: String) {
    defer { group.agentEnded() }
    var runtime = JSRuntime()
    runtime.stepLimit = Test262Run.stepLimit
    let listener = Listener()
    install(in: &runtime, listener: listener)
    let code = try? JSRuntime.compile(source)
    if let code { _ = try? runtime.run(code) }
    group.agentStarted(isListening: listener.callback != nil)
    do {
      if let callback = listener.callback, let message = group.receive() {
        let buffer = try sharedArrayBuffer(over: message, in: &runtime)
        let number = message.number.map(JSValue.number) ?? .undefined
        _ = try runtime.callFunction(
          runtime.heap.value(of: callback), this: .undefined, arguments: [buffer, number])
      }
      try runtime.runPendingJobs()
      try Test262Agent.runTimeoutJobs(&runtime, for: .seconds(Test262AgentGroup.patience))
    } catch {
      group.report("agent threw \(Test262Run.describe(error.value, in: &runtime))")
    }
  }

  /// A SharedArrayBuffer of this agent's realm over the broadcast's block.
  private func sharedArrayBuffer(
    over message: Test262AgentGroup.Broadcast, in runtime: inout JSRuntime
  ) throws(JSThrow) -> JSValue {
    let global = JSValue.object(runtime.globalObject(realm: 0))
    let constructor = try runtime.property("SharedArrayBuffer", of: global)
    let prototype = try runtime.property("prototype", of: constructor)
    guard let prototype = prototype.object else { return .undefined }
    let data = ArrayBufferData(sharedBlock: message.block, maxByteLength: message.maxByteLength)
    return .object(runtime.heap.makeArrayBuffer(data, prototype: prototype))
  }

  /// Defines the agent's `$262.agent`.
  private func install(in runtime: inout JSRuntime, listener: Listener) {
    let global = runtime.globalObject(realm: 0)
    let host = runtime.makePlainObject(realm: 0)
    runtime.defineProperty("$262", .object(host), on: global)
    let agent = runtime.makePlainObject(realm: 0)
    runtime.defineProperty("agent", .object(agent), on: host)
    Test262Agent.defineClock(on: agent, in: &runtime, realm: 0)
    runtime.defineFunction("receiveBroadcast", length: 1, on: agent) {
      runtime, call throws(JSThrow) in
      listener.callback = runtime.heap.makePersistentRoot(runtime.argument(call, 0))
      return .undefined
    }
    runtime.defineFunction("report", length: 1, on: agent) {
      [group] runtime, call throws(JSThrow) in
      group.report(try runtime.string(of: runtime.argument(call, 0)))
      return .undefined
    }
    runtime.defineFunction("leaving", length: 0, on: agent) { _, _ throws(JSThrow) in .undefined }
  }
}
