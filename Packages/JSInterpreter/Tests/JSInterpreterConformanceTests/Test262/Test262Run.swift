import Foundation
import JSBytecode
import JSHeap
import JSInterpreter
import Synchronization

/// One test262 test run in one mode, in a fresh runtime, with the harness
/// files it asks for run first as scripts of their own.
struct Test262Run {
  let source: String
  let metadata: Test262Metadata
  let mode: Test262Metadata.Mode
  /// The test file's path: a Module's key, which the `_FIXTURE.js` files
  /// it imports are found beside.
  var path = ""
  /// The agents the test starts with `$262.agent.start`.
  let agents = Test262AgentGroup()

  /// A run that does not finish within this many loop iterations and calls
  /// is a failure, not a hang.
  static let stepLimit = 5_000_000

  /// Whether the test passed.
  func passes() -> Bool {
    failure() == nil
  }

  /// Why the test failed, or nil if it passed.
  func failure() -> String? {
    var runtime = JSRuntime()
    runtime.stepLimit = Self.stepLimit
    let log = OutputLog()
    runtime.output = { log.lines.append($0) }
    Test262Host.install(in: &runtime, group: agents)
    for file in metadata.harness {
      guard let code = Test262Harness.code(for: file) else { return "\(file) does not compile" }
      do { _ = try runtime.run(code) } catch {
        return "\(file) threw \(Self.describe(error.value, in: &runtime))"
      }
    }
    if mode == .module { return moduleFailure(&runtime, log: log) }
    let text = mode == .strict ? "\"use strict\";\n" + source : source
    let code: CodeBlock
    do {
      code = try JSRuntime.compile(text)
    } catch {
      if case .syntax = error, metadata.negativePhase == "parse" { return nil }
      return "does not compile: \(error)"
    }
    if metadata.negativePhase == "parse" || metadata.negativePhase == "resolution" {
      return "compiled, but should not"
    }
    // `import()` in a Script finds the files beside it.
    runtime.moduleLoader = Self.fixtureLoader
    do {
      _ = try runtime.run(code, key: path)
    } catch {
      return thrownFailure(error.value, in: &runtime)
    }
    return finish(&runtime, log: log)
  }

  /// Why a run that threw `value` failed, or nil if the test expects it.
  func thrownFailure(_ value: JSValue, in runtime: inout JSRuntime) -> String? {
    let thrown = Self.describe(value, in: &runtime)
    guard metadata.negativePhase == "runtime", let type = metadata.negativeType else {
      return "threw \(thrown)"
    }
    return Self.constructorName(of: value, in: &runtime) == type
      ? nil : "threw \(thrown), not a \(type)"
  }

  /// Runs the jobs the test queued, then checks how an async test ended.
  func finish(_ runtime: inout JSRuntime, log: OutputLog) -> String? {
    do {
      try runtime.runPendingJobs()
      // A test with agents may wait on their reports for longer.
      let limit =
        agents.hasStarted ? .seconds(Test262AgentGroup.patience) : Test262Agent.timeoutJobLimit
      try Test262Agent.runTimeoutJobs(&runtime, for: limit)
    } catch {
      return "a promise job threw \(Self.describe(error.value, in: &runtime))"
    }
    if metadata.flags.contains("async"), !log.lines.contains("Test262:AsyncTestComplete") {
      return "did not print Test262:AsyncTestComplete: \(log.lines.joined(separator: " | "))"
    }
    return metadata.negativePhase == nil ? nil : "threw nothing"
  }

  /// A thrown value as text, for reading why a run failed.
  static func describe(_ value: JSValue, in runtime: inout JSRuntime) -> String {
    (try? runtime.string(of: value)) ?? runtime.display(value)
  }

  /// The `name` of the thrown value's constructor, as test262 compares
  /// error types.
  static func constructorName(of value: JSValue, in runtime: inout JSRuntime) -> String? {
    guard value.isObject,
      let constructor = try? runtime.property("constructor", of: value),
      let name = try? runtime.property("name", of: constructor),
      let text = try? runtime.string(of: name)
    else { return nil }
    return text
  }
}

/// What `print` wrote during a run.
final class OutputLog {
  var lines: [String] = []
}

/// The harness files, compiled once and shared by every run.
enum Test262Harness {
  private static let cache = Mutex<[String: CodeBlock?]>([:])

  static func code(for file: String) -> CodeBlock? {
    if let cached = cache.withLock({ $0[file] }) { return cached }
    let url = Test262.suiteRoot.appending(path: "harness").appending(path: file)
    let code = (try? String(contentsOf: url, encoding: .utf8)).flatMap {
      try? JSRuntime.compile($0)
    }
    cache.withLock { $0[file] = code }
    return code
  }
}

/// The host-defined `$262` object (INTERPRETING.md), as far as the engine
/// can support it: `global`, `gc`, `evalScript`, `createRealm`,
/// `detachArrayBuffer`, `IsHTMLDDA`, and `agent` (`Test262Agent`).
enum Test262Host {
  /// Defines `$262` on the realm's global object and returns it.
  @discardableResult
  static func install(
    in runtime: inout JSRuntime, realm: Int = 0, group: Test262AgentGroup = Test262AgentGroup()
  ) -> JSObject {
    let host = runtime.makePlainObject(realm: realm)
    let global = runtime.globalObject(realm: realm)
    runtime.defineProperty("$262", .object(host), on: global)
    runtime.defineProperty("global", .object(global), on: host)
    runtime.defineFunction("gc", length: 0, on: host, realm: realm) { runtime, _ throws(JSThrow) in
      runtime.heap.collectGarbage()
      return .undefined
    }
    runtime.defineFunction("evalScript", length: 1, on: host, realm: realm) {
      runtime, call throws(JSThrow) in
      try evalScript(&runtime, call, realm: realm)
    }
    runtime.defineFunction("createRealm", length: 0, on: host, realm: realm) {
      runtime, _ throws(JSThrow) in
      .object(install(in: &runtime, realm: runtime.addRealm(), group: group))
    }
    runtime.defineFunction("detachArrayBuffer", length: 1, on: host, realm: realm) {
      runtime, call throws(JSThrow) in
      try runtime.detachArrayBuffer(runtime.argument(call, 0))
      return .null
    }
    // An object with [[IsHTMLDDA]] that returns null when called with no
    // arguments or with "".
    let htmlDDA = runtime.defineFunction("IsHTMLDDA", length: 0, on: host, realm: realm) {
      runtime, call throws(JSThrow) in
      if runtime.arguments(call).isEmpty { return .null }
      guard let string = runtime.argument(call, 0).string else { return .undefined }
      return runtime.heap.length(of: string) == 0 ? .null : .undefined
    }
    runtime.heap.markHTMLDDA(htmlDDA)
    Test262Agent.install(on: host, in: &runtime, realm: realm, group: group)
    return host
  }

  static func evalScript(_ runtime: inout JSRuntime, _ call: HostCall, realm: Int) throws(JSThrow)
    -> JSValue
  {
    let source = try runtime.string(of: runtime.argument(call, 0))
    let code: CodeBlock
    do {
      code = try JSRuntime.compile(source)
    } catch {
      throw runtime.makeError(.syntaxError, "\(error)")
    }
    return try runtime.run(code, realm: realm)
  }
}
