import JSHeap
import JSInterpreter

/// The project's own JavaScript engine's `JSON.parse` and `JSON.stringify`, which parse with
/// Infra's JSON text grammar. The text is a string in the realm before the timed work starts.
public final class JSInterpreterCandidate: JSONCandidate {
  public let name = "JSInterpreter"
  private var runtime = JSRuntime()

  public init() {}

  public func prepare(_ text: String) {
    let string = runtime.heap.makeString(text)
    runtime.defineProperty("benchmarkText", .string(string), on: runtime.globalObject())
  }

  public func parse() throws {
    try evaluate("globalThis.parsed = JSON.parse(benchmarkText); undefined")
  }

  public func serialize() throws -> String {
    let value = try evaluate("JSON.stringify(parsed)")
    do {
      return try runtime.string(of: value)
    } catch {
      throw CandidateFailure("JSInterpreter could not read the result")
    }
  }

  @discardableResult
  private func evaluate(_ source: String) throws -> JSValue {
    do {
      return try runtime.evaluateScript(source)
    } catch {
      throw CandidateFailure("JSInterpreter failed: \(error)")
    }
  }
}
