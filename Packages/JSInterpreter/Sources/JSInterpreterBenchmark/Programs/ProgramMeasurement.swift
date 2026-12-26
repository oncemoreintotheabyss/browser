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
    ] + methodPrograms(calls: calls) + getterPrograms(calls: calls) + [
      Program(
        title: "loop at the top level of a script", unit: "iteration", count: loops,
        source: "let s = 0; for (let i = 0; i < \(loops); i++) { s = (s + i * 3) % 1000003 } s",
        expected: ""),
      Program(
        title: "recursive calls (fib)", unit: "call", count: fibonacciCalls(25),
        source: "function fib(n) { return n < 2 ? n : fib(n - 1) + fib(n - 2) } fib(25)",
        expected: "75025"),
    ] + constructionPrograms(calls: calls)
  }

  /// Calls of methods found on a prototype: a class's, and an array's.
  static func methodPrograms(calls: Int) -> [Program] {
    [
      Program(
        title: "method calls on a class instance", unit: "call", count: calls,
        source: """
          class Counter { constructor() { this.n = 0 } add(i) { this.n = (this.n + i) % 1000003 } }
          function run() {
            const counter = new Counter(); for (let i = 0; i < \(calls); i++) counter.add(i)
            return counter.n
          }
          run()
          """,
        expected: ""),
      Program(
        title: "array push", unit: "call", count: calls,
        source: """
          function run() {
            let list = []; let s = 0
            for (let i = 0; i < \(calls); i++) {
              list.push(i); if (list.length === 1000) { s += list.length; list = [] }
            }
            return s
          }
          run()
          """,
        expected: ""),
    ]
  }

  /// Reads of accessors found on a prototype, as every DOM attribute is: a
  /// class's getter, and a built-in's.
  static func getterPrograms(calls: Int) -> [Program] {
    [
      Program(
        title: "getter on a class prototype", unit: "read", count: calls,
        source: """
          class Box { constructor() { this.v = 3 } get size() { return this.v } }
          function run() {
            const box = new Box(); let s = 0
            for (let i = 0; i < \(calls); i++) s = (s + box.size) % 1000003
            return s
          }
          run()
          """,
        expected: ""),
      Program(
        title: "Map size", unit: "read", count: calls,
        source: """
          function run() {
            const map = new Map([[1, 1], [2, 2]]); let s = 0
            for (let i = 0; i < \(calls); i++) s = (s + map.size) % 1000003
            return s
          }
          run()
          """,
        expected: ""),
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

extension ProgramMeasurement {
  /// Objects made by adding their properties one at a time: a class's
  /// constructor, and assignments to an empty object.
  static func constructionPrograms(calls: Int) -> [Program] {
    [
      Program(
        title: "constructing a class instance with three fields", unit: "object", count: calls,
        source: """
          class Point { constructor(x, y) { this.x = x; this.y = y; this.z = x + y } }
          function run() {
            let s = 0
            for (let i = 0; i < \(calls); i++) { const p = new Point(i, 1); s = (s + p.z) % 1000003 }
            return s
          }
          run()
          """,
        expected: ""),
      Program(
        title: "assigning three properties to an empty object", unit: "object", count: calls,
        source: """
          function run() {
            let s = 0
            for (let i = 0; i < \(calls); i++) {
              const p = {}; p.x = i; p.y = 1; p.z = i + 1; s = (s + p.z) % 1000003
            }
            return s
          }
          run()
          """,
        expected: ""),
    ]
  }
}
