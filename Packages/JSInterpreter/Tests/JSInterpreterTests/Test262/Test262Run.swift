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

  /// A run that does not finish within this many loop iterations and calls
  /// is a failure, not a hang.
  static let stepLimit = 5_000_000

  /// Whether the test passed.
  func passes() -> Bool {
    if mode == .module { return false }
    var runtime = JSRuntime()
    runtime.stepLimit = Self.stepLimit
    let log = OutputLog()
    runtime.output = { log.lines.append($0) }
    Test262Host.install(in: &runtime)
    for file in metadata.harness {
      guard let code = Test262Harness.code(for: file) else { return false }
      do { _ = try runtime.run(code) } catch { return false }
    }
    let text = mode == .strict ? "\"use strict\";\n" + source : source
    let code: CodeBlock
    do {
      code = try JSRuntime.compile(text)
    } catch {
      if case .syntax = error { return metadata.negativePhase == "parse" }
      return false
    }
    if metadata.negativePhase == "parse" || metadata.negativePhase == "resolution" { return false }
    do {
      _ = try runtime.run(code)
    } catch {
      guard metadata.negativePhase == "runtime", let type = metadata.negativeType else {
        return false
      }
      return Self.constructorName(of: error.value, in: &runtime) == type
    }
    if metadata.flags.contains("async") {
      return log.lines.contains("Test262:AsyncTestComplete")
    }
    return metadata.negativePhase == nil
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
/// can support it: `global`, `gc`, and `evalScript`.
enum Test262Host {
  static func install(in runtime: inout JSRuntime) {
    let host = runtime.makePlainObject()
    let global = runtime.globalObject()
    runtime.defineProperty("$262", .object(host), on: global)
    runtime.defineProperty("global", .object(global), on: host)
    runtime.defineFunction("gc", length: 0, on: host) { runtime, _ throws(JSThrow) in
      runtime.heap.collectGarbage()
      return .undefined
    }
    runtime.defineFunction("evalScript", length: 1, on: host, Self.evalScript)
  }

  static func evalScript(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let source = try runtime.string(of: runtime.argument(call, 0))
    let code: CodeBlock
    do {
      code = try JSRuntime.compile(source)
    } catch {
      throw runtime.makeError(.syntaxError, "\(error)")
    }
    return try runtime.run(code)
  }
}
