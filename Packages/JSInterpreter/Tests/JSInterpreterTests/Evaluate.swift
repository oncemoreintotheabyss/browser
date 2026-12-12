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

/// Runs `source` in the main realm, with `other` bound to a second realm's
/// global object and `F` to a function of that realm whose `prototype` is
/// not an object.
func evaluateWithOtherRealm(_ source: String) -> String {
  var runtime = JSRuntime()
  let realm = runtime.addRealm()
  let function = try? runtime.evaluateScript(
    "function F() {} F.prototype = null; F", realm: realm)
  let global = runtime.globalObject()
  runtime.defineProperty("other", .object(runtime.globalObject(realm: realm)), on: global)
  runtime.defineProperty("F", function ?? .undefined, on: global)
  return evaluate(source, in: &runtime)
}
