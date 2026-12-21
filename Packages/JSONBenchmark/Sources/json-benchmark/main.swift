// Times JSON parsing and serializing on nativejson-benchmark's data, for Infra, Foundation,
// JavaScriptCore, and JSInterpreter. Run it with `script/benchmark`; it is not part of the test
// run. It prints a Markdown table to read, not a pass or a fail.

import Foundation
import JSONBenchmark

let packageRoot = URL(filePath: #filePath)
  .deletingLastPathComponent()  // json-benchmark
  .deletingLastPathComponent()  // Sources
  .deletingLastPathComponent()  // JSONBenchmark
let data = packageRoot.appending(path: "Suites/nativejson-benchmark/data")

let names = ["canada.json", "citm_catalog.json", "twitter.json"]
let documents = try names.map { name in
  let bytes = try Data(contentsOf: data.appending(path: name))
  return Benchmark.Document(name: name, text: String(decoding: bytes, as: UTF8.self))
}
let candidates: [any JSONCandidate] = [
  InfraCandidate(),
  JSONSerializationCandidate(),
  CodableCandidate(),
  try JavaScriptCoreCandidate(),
  JSInterpreterCandidate(),
]

let benchmark = Benchmark()
let rows = try benchmark.rows(documents: documents, candidates: candidates)
print("\(benchmark.warmUps) warm-up runs, then \(benchmark.rounds) timed runs of each job")
print()
print(Benchmark.report(rows))
