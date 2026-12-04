// Measures the interpreter. Run it with `script/benchmark`; it is not part of
// the test run. The results and the decisions they drove are recorded in this
// package's AGENT.md.

let scale = CommandLine.arguments.dropFirst().first.flatMap { Int($0) } ?? 1_000_000
let rounds = 5

print("JSInterpreter benchmark: best of \(rounds) rounds")
print()
print("## Programs, from source to result")
print()
let programs = ProgramMeasurement(rounds: rounds)
printTable(
  header: ["Program", "Work", "Milliseconds", "Nanoseconds per unit"],
  rows: ProgramMeasurement.programs(scale: scale).map(programs.measure)
)
print("## Dispatch prototypes: one counting loop, \(10 * scale) iterations")
print()
printTable(
  header: ["Machine", "Instructions per iteration", "Nanoseconds per iteration"],
  rows: DispatchMeasurement(iterations: 10 * scale, rounds: rounds).measure()
)
