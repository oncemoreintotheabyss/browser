import JSHeap
import JSInterpreter

/// Runs a script in a fresh runtime and shows its completion value, or the
/// uncaught exception as `Uncaught <value>`, or a syntax error.
func evaluate(_ source: String, policy: CollectionPolicy = .standard) -> String {
  var runtime = JSRuntime(policy: policy)
  return evaluate(source, in: &runtime)
}

func evaluate(_ source: String, in runtime: inout JSRuntime) -> String {
  do {
    let value = try runtime.evaluateScript(source)
    return runtime.display(value)
  } catch {
    switch error {
    case .syntax(let message): return "SyntaxError: \(message)"
    case .unsupported(let message): return "Unsupported: \(message)"
    case .uncaught(let value): return "Uncaught \(runtime.display(value))"
    }
  }
}
