// Compares candidate designs for the JavaScript heap. Run it with
// `script/benchmark`; it is not part of the test run. The results and the
// decisions they drove are recorded in this package's AGENT.md.

let count = CommandLine.arguments.dropFirst().first.flatMap { Int($0) } ?? 1_000_000
let rounds = 5

func check(_ titles: [String], _ answers: [[Double]]) {
  for (title, answer) in zip(titles, answers) where answer != answers[0] {
    fatalError("\(title) disagrees with \(titles[0]): \(answer) versus \(answers[0])")
  }
}

print("JSHeap design study: \(count) items, best of \(rounds) rounds, nanoseconds per item")
print()

let valueWorkload = ValueWorkload(count: count)
let values = [
  ValueMeasurement.measure(NaNBoxedValue.self, workload: valueWorkload, rounds: rounds),
  ValueMeasurement.measure(ClassPayloadEnumValue.self, workload: valueWorkload, rounds: rounds),
  ValueMeasurement.measure(IndexPayloadEnumValue.self, workload: valueWorkload, rounds: rounds),
  ValueMeasurement.measure(TaggedIndexValue.self, workload: valueWorkload, rounds: rounds),
]
check(values.map(\.title), values.map(\.answers))
print("## Value representation")
print()
printTable(
  header: [
    "Candidate", "Size", "Stride", "Build", "Move", "Sum numbers", "Count objects", "Compare",
  ],
  rows: values.map { $0.row(count: count) }
)

let heapWorkload = HeapWorkload(objectCount: count)
let heaps = [
  HeapMeasurement.measure(ARCClassHeap.self, workload: heapWorkload, rounds: rounds),
  HeapMeasurement.measure(UnmanagedClassHeap.self, workload: heapWorkload, rounds: rounds),
  HeapMeasurement.measure(RowArenaHeap.self, workload: heapWorkload, rounds: rounds),
  HeapMeasurement.measure(SlotPoolHeap.self, workload: heapWorkload, rounds: rounds),
  HeapMeasurement.measure(InlineSlotArenaHeap.self, workload: heapWorkload, rounds: rounds),
  HeapMeasurement.measure(RawPageHeap.self, workload: heapWorkload, rounds: rounds),
  HeapMeasurement.measure(PublicAPIHeap.self, workload: heapWorkload, rounds: rounds),
]
check(heaps.map(\.title), heaps.map(\.answers))
print("## Object storage and lifetime")
print()
printTable(
  header: [
    "Candidate", "Bytes per object", "Build", "Chase", "Rewire", "Trace", "Drop half and collect",
    "Teardown", "Unsafe lines",
  ],
  rows: heaps.map { $0.row(count: count) }
)

let rooting = [
  RootingMeasurement.measure(UnrootedPair.self, calls: count, rounds: rounds),
  RootingMeasurement.measure(SafepointPair.self, calls: count, rounds: rounds),
  RootingMeasurement.measure(HandleScopePair.self, calls: count, rounds: rounds),
  RootingMeasurement.measure(RegisterFilePair.self, calls: count, rounds: rounds),
  RootingMeasurement.measure(PinnedPair.self, calls: count, rounds: rounds),
]
let objectCount = count / 10
print("## Property lookup: \(objectCount) objects of eight properties, one access each")
print()
printTable(
  header: ["Candidate", "Bytes per object", "Build per object", "Lookup"],
  rows: PropertyLookup.measure(objectCount: objectCount, rounds: rounds)
)

print("## Who owns the heap")
print()
printTable(
  header: ["Owner", "Allocate, write, read"],
  rows: HeapOwnership.measure(count: count, rounds: rounds)
)

print("## Roots: a built-in that allocates twice")
print()
printTable(
  header: ["Mechanism", "Per call, collections included", "Results intact"],
  rows: rooting.map { $0.row(calls: count) }
)
