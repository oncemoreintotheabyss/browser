/// Times one heap design on the heap workload.
struct HeapMeasurement {
  var title: String
  var unsafeLines: Int
  var bytesPerObject = 0
  var build = Timing()
  var chase = Timing()
  var rewire = Timing()
  var trace = Timing()
  var collect = Timing()
  var teardown = Timing()
  var answers: [Double] = []

  static func measure<Heap: HeapCandidate & ~Copyable>(
    _ heap: Heap.Type,
    workload: HeapWorkload,
    rounds: Int
  ) -> HeapMeasurement {
    var measurement = HeapMeasurement(title: heap.title, unsafeLines: heap.unsafeLines)
    for _ in 0..<rounds {
      measurement.answers = measurement.round(Heap.self, workload: workload)
    }
    return measurement
  }

  private mutating func round<Heap: HeapCandidate & ~Copyable>(
    _ heap: Heap.Type,
    workload: HeapWorkload
  ) -> [Double] {
    let count = workload.objectCount
    var heap = Heap()
    let before = bytesInUse()
    build.record { heap.build(workload) }
    bytesPerObject = (bytesInUse() - before) / count
    var answers: [Double] = []
    chase.record { answers.append(heap.chase(steps: count)) }
    rewire.record { heap.rewire(workload) }
    trace.record { answers.append(Double(heap.trace())) }
    // Timed together: under ARC some of the dropped objects die as soon as
    // they are unlinked, before the collector runs.
    collect.record {
      heap.dropHalf(objectCount: count)
      answers.append(Double(heap.collect()))
    }
    answers.append(heap.chase(steps: count))
    answers.append(Double(heap.trace()))
    teardown.record { heap.teardown() }
    return answers
  }

  func row(count: Int) -> [String] {
    [title, "\(bytesPerObject)"]
      + [build, chase, rewire, trace].map { $0.perItem(count) }
      + [collect.perItem(count), teardown.perItem(count), "\(unsafeLines)"]
  }
}
