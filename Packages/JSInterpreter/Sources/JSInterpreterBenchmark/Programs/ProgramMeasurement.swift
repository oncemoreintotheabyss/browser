import JSHeap
import JSInterpreter

/// Small JavaScript programs run through the whole engine, from source to
/// result, each timed as the best of several runs in a fresh runtime.
struct ProgramMeasurement {
  struct Program {
    let title: String
    /// What one unit of `count` is, for the per-item column.
    let unit: String
    let count: Int
    let source: String
    let expected: String
  }

  let rounds: Int

  static func programs(scale: Int) -> [Program] {
    let loops = 10 * scale
    let calls = scale
    return [
      Program(
        title: "loop with arithmetic", unit: "iteration", count: loops,
        source: """
          function run() {
            let s = 0; for (let i = 0; i < \(loops); i++) { s = (s + i * 3) % 1000003 } return s
          }
          run()
          """,
        expected: ""),
      Program(
        title: "property access, one shape", unit: "iteration", count: loops,
        source: """
          function run() {
            const p = { x: 1, y: 2 }; let s = 0;
            for (let i = 0; i < \(loops); i++) { p.x = p.y + i; s += p.x } return s
          }
          run()
          """,
        expected: ""),
      Program(
        title: "closures", unit: "closure", count: calls,
        source: """
          function adder(n) { return (m) => n + m }
          function run() {
            let s = 0; for (let i = 0; i < \(calls); i++) s = adder(i)(s) % 1000003; return s
          }
          run()
          """,
        expected: ""),
      Program(
        title: "loop at the top level of a script", unit: "iteration", count: loops,
        source: "let s = 0; for (let i = 0; i < \(loops); i++) { s = (s + i * 3) % 1000003 } s",
        expected: ""),
      Program(
        title: "recursive calls (fib)", unit: "call", count: fibonacciCalls(25),
        source: "function fib(n) { return n < 2 ? n : fib(n - 1) + fib(n - 2) } fib(25)",
        expected: "75025"),
    ]
  }

  /// How many calls `fib(argument)` makes.
  static func fibonacciCalls(_ argument: Int) -> Int {
    var calls = [1, 1]
    while calls.count <= argument {
      calls.append(calls[calls.count - 1] + calls[calls.count - 2] + 1)
    }
    return calls[argument]
  }

  func measure(_ program: Program) -> [String] {
    var timing = Timing()
    var result = ""
    for _ in 0..<rounds {
      var runtime = JSRuntime()
      timing.record {
        result =
          (try? runtime.evaluateScript(program.source)).map { runtime.display($0) } ?? "error"
      }
    }
    if !program.expected.isEmpty, result != program.expected {
      fatalError("\(program.title) computed \(result), not \(program.expected)")
    }
    return [
      program.title, "\(program.count) \(program.unit)s", oneDecimal(timing.milliseconds),
      timing.perItem(program.count),
    ]
  }
}
