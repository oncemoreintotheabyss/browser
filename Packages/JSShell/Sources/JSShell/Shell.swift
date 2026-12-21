import JSHeap
import JSInterpreter

/// One JavaScript runtime and the text a REPL or script runner shows for
/// what it does. Every line or file runs in the same realm, so declarations
/// carry over.
struct Shell: ~Copyable {
  var runtime: JSRuntime

  init(output: @escaping (String) -> Void) {
    runtime = JSRuntime()
    runtime.output = output
  }

  /// The outcome of evaluating some source text.
  enum Outcome: Equatable {
    /// The completion value, shown as a console shows it.
    case value(String)
    /// An exception nothing caught, or a SyntaxError.
    case error(String)
    /// The source ended in the middle of something: read more.
    case incomplete
  }

  mutating func evaluate(_ source: String) -> Outcome {
    do {
      let value = try runtime.evaluateScript(source)
      return .value(runtime.display(value))
    } catch {
      switch error {
      case .syntax(let message):
        return Self.isAtEnd(message, of: source) ? .incomplete : .error("SyntaxError: \(message)")
      case .unsupported(let message): return .error("SyntaxError: \(message)")
      case .uncaught(let value): return .error("Uncaught \(runtime.display(value))")
      }
    }
  }

  /// Runs the promise jobs the last input queued, and the jobs they queue, as a host does
  /// after each script. A job's uncaught exception is written to the output; what stops the
  /// jobs altogether is returned, shown like an uncaught exception.
  mutating func runPendingJobs() -> String? {
    do {
      try runtime.runPendingJobs()
      return nil
    } catch {
      return "Uncaught \(runtime.display(error.value))"
    }
  }

  /// Whether a syntax error says the input ended too soon, so a REPL should
  /// keep reading lines.
  static func isAtEnd(_ message: String, of source: String) -> Bool {
    let lowercased = message.lowercased()
    return lowercased.contains("end of input") || lowercased.contains("unterminated template")
      || lowercased.contains("unterminated comment")
  }
}
