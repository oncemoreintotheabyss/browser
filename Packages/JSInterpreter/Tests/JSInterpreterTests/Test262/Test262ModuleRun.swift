import JSBytecode
import JSHeap
import JSInterpreter

/// A test run as a Module. Only a module that imports and exports nothing
/// runs yet; one that does fails to compile.
extension Test262Run {
  /// Compiles and runs the test as a Module, then runs the jobs it queued
  /// and checks how the promise of its evaluation settled.
  func moduleFailure(_ runtime: inout JSRuntime, log: OutputLog) -> String? {
    let code: CodeBlock
    do {
      code = try JSRuntime.compileModule(source)
    } catch {
      if case .syntax = error, metadata.negativePhase == "parse" { return nil }
      return "does not compile: \(error)"
    }
    if metadata.negativePhase == "parse" || metadata.negativePhase == "resolution" {
      return "compiled, but should not"
    }
    do {
      let promise = try runtime.runModule(code)
      try Self.observe(promise, in: &runtime)
      try runtime.runPendingJobs()
    } catch {
      return thrownFailure(error.value, in: &runtime)
    }
    let global = JSValue.object(runtime.globalObject())
    let rejected = (try? runtime.property(Self.rejectedName, of: global)) ?? .undefined
    if rejected == .boolean(true) {
      let reason = (try? runtime.property(Self.reasonName, of: global)) ?? .undefined
      return thrownFailure(reason, in: &runtime)
    }
    return finish(&runtime, log: log)
  }

  private static let rejectedName = "$262ModuleRejected"
  private static let reasonName = "$262ModuleRejection"

  /// Calls `then` on the evaluation's promise with a handler that keeps
  /// the rejection on the global object, where the collector sees it.
  private static func observe(_ promise: JSValue, in runtime: inout JSRuntime) throws(JSThrow) {
    let global = runtime.globalObject()
    let handlers = runtime.makePlainObject()
    let onRejected = runtime.defineFunction("onRejected", length: 1, on: handlers) {
      runtime, call throws(JSThrow) in
      let global = runtime.globalObject()
      runtime.defineProperty(rejectedName, .boolean(true), on: global)
      runtime.defineProperty(reasonName, runtime.argument(call, 0), on: global)
      return .undefined
    }
    runtime.defineProperty(rejectedName, .boolean(false), on: global)
    let then = try runtime.property("then", of: promise)
    _ = try runtime.callFunction(
      then, this: promise, arguments: [.undefined, .object(onRejected)])
  }
}
