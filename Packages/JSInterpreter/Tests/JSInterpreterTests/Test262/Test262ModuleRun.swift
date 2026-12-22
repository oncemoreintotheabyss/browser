import Foundation
import JSBytecode
import JSHeap
import JSInterpreter

/// A test run as a Module, keyed by its path, importing the files beside
/// it.
extension Test262Run {
  /// Compiles, links, and runs the test as a Module, then runs the jobs it
  /// queued and checks how the promise of its evaluation settled. One with
  /// `phase: resolution` passes if loading or linking throws its error.
  func moduleFailure(_ runtime: inout JSRuntime, log: OutputLog) -> String? {
    let code: CodeBlock
    do {
      code = try JSRuntime.compileModule(source)
    } catch {
      if case .syntax = error, metadata.negativePhase == "parse" { return nil }
      return "does not compile: \(error)"
    }
    if metadata.negativePhase == "parse" { return "compiled, but should not" }
    runtime.moduleLoader = Self.fixtureLoader
    let promise: JSValue
    do {
      try Self.keepPromiseThen(in: &runtime)
      promise = try runtime.runModule(code, key: path)
    } catch {
      return resolutionFailure(error.value, in: &runtime)
    }
    if metadata.negativePhase == "resolution" { return "linked, but should not" }
    do {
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

  /// Why a run whose loading or linking threw `value` failed, or nil if
  /// the test expects that error at resolution.
  private func resolutionFailure(_ value: JSValue, in runtime: inout JSRuntime) -> String? {
    let thrown = Self.describe(value, in: &runtime)
    guard metadata.negativePhase == "resolution", let type = metadata.negativeType else {
      return "did not link: \(thrown)"
    }
    return Self.constructorName(of: value, in: &runtime) == type
      ? nil : "did not link: \(thrown), not a \(type)"
  }

  /// Finds a module beside the module importing it, by its relative path,
  /// as test262's `_FIXTURE.js` files are.
  static var fixtureLoader: ModuleLoader {
    ModuleLoader(
      resolve: { specifier, referrer in
        let directory = URL(filePath: referrer).deletingLastPathComponent()
        return directory.appending(path: specifier).standardizedFileURL.path
      },
      load: { key in try? String(contentsOf: URL(filePath: key), encoding: .utf8) })
  }

  private static let rejectedName = "$262ModuleRejected"
  private static let reasonName = "$262ModuleRejection"

  private static let thenName = "$262PromiseThen"

  /// Keeps `Promise.prototype.then` on the global object before the test
  /// runs, so that observing the evaluation does not call a `then` the test
  /// replaced.
  private static func keepPromiseThen(in runtime: inout JSRuntime) throws(JSThrow) {
    let global = JSValue.object(runtime.globalObject())
    let promise = try runtime.property("Promise", of: global)
    let prototype = try runtime.property("prototype", of: promise)
    let then = try runtime.property("then", of: prototype)
    runtime.defineProperty(thenName, then, on: runtime.globalObject())
  }

  /// Calls the original `then` on the evaluation's promise with a handler
  /// that keeps the rejection on the global object, where the collector
  /// sees it.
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
    let then = try runtime.property(thenName, of: .object(global))
    _ = try runtime.callFunction(
      then, this: promise, arguments: [.undefined, .object(onRejected)])
  }
}
