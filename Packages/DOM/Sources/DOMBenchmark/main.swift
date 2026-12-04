// Compares candidate storage designs for the node tree. Run it with
// `script/benchmark`; it is not part of the test run. The results and the
// decision they drove are recorded in this package's AGENT.md.

/// The link value that means "no node" in the arena candidates.
let none = UInt32.max

/// The name stored on nodes that are not elements.
let textName = UInt32.max

let arguments = CommandLine.arguments.dropFirst()
let nodeCount = arguments.first.flatMap { Int($0) } ?? 1_000_000
/// With `public`, only `DOMTree` itself is measured: quicker when comparing two
/// versions of it on a busy machine. With `recording` as well, it records its
/// changes while building.
let onlyPublicAPI = arguments.dropFirst().first == "public"
/// With `attributes`, only the attribute storage candidates and `DOMTree`.
let onlyAttributes = arguments.dropFirst().first == "attributes"
let rounds = 7
var workload = Workload(nodeCount: nodeCount)
workload.recordsChanges = onlyPublicAPI && arguments.dropFirst(2).first == "recording"

@MainActor
func attributeMeasurements() -> [Measurement] {
  [
    Measurement.measure(
      NamedRowArena<AttributeListPerElement>.self,
      workload: workload,
      rounds: rounds
    ),
    Measurement.measure(
      NamedRowArena<AttributesInOneArray>.self,
      workload: workload,
      rounds: rounds
    ),
  ]
}

let measurements =
  if onlyPublicAPI {
    [Measurement.measure(PublicAPITree.self, workload: workload, rounds: rounds)]
  } else if onlyAttributes {
    attributeMeasurements()
      + [Measurement.measure(PublicAPITree.self, workload: workload, rounds: rounds)]
  } else {
    [
      Measurement.measure(ChildArrayClassGraph.self, workload: workload, rounds: rounds),
      Measurement.measure(LinkedClassGraph.self, workload: workload, rounds: rounds),
      Measurement.measure(RowArena.self, workload: workload, rounds: rounds),
      Measurement.measure(ColumnArena.self, workload: workload, rounds: rounds),
    ] + attributeMeasurements()
      + [Measurement.measure(PublicAPITree.self, workload: workload, rounds: rounds)]
  }

for measurement in measurements where measurement.answers != measurements[0].answers {
  fatalError("\(measurement.title) disagrees with \(measurements[0].title)")
}

print("\(nodeCount) nodes, best of \(rounds) rounds, nanoseconds per node")
print()
print(
  "| Candidate | Bytes per node | Build | Match name | Match class | Walk to root | Rotate | Teardown |"
)
print("|---|---:|---:|---:|---:|---:|---:|---:|")
for measurement in measurements {
  print(measurement.row(nodeCount: nodeCount))
}
