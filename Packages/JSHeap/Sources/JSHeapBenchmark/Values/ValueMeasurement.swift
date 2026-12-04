/// Times one value representation on the value workload.
struct ValueMeasurement {
  var title: String
  var size: Int
  var stride: Int
  var build = Timing()
  var move = Timing()
  var sumNumbers = Timing()
  var countObjects = Timing()
  var compare = Timing()
  var answers: [Double] = []

  static func measure<Value: ValueCandidate>(
    _ value: Value.Type,
    workload: ValueWorkload,
    rounds: Int
  ) -> ValueMeasurement {
    var measurement = ValueMeasurement(
      title: value.title,
      size: MemoryLayout<Value>.size,
      stride: MemoryLayout<Value>.stride
    )
    for _ in 0..<rounds {
      measurement.answers = measurement.round(Value.self, workload: workload)
    }
    return measurement
  }

  private mutating func round<Value: ValueCandidate>(
    _ value: Value.Type,
    workload: ValueWorkload
  ) -> [Double] {
    let world = ValueWorld(objectCount: workload.objectCount, stringCount: workload.stringCount)
    let count = workload.items.count
    var values: [Value] = []
    build.record {
      values.reserveCapacity(count)
      for item in workload.items { values.append(Value.make(item, in: world)) }
    }
    // What an interpreter does all day: copy a value from one register to
    // another, overwriting what was there.
    var registers = values
    move.record {
      for index in 0..<count { registers[index] = values[(index &* 7919) % count] }
    }
    var sum = 0.0
    sumNumbers.record {
      for value in registers { sum += value.number(in: world) ?? 0 }
    }
    var objects = 0
    countObjects.record {
      for value in registers where value.isObject { objects += 1 }
    }
    var equal = 0
    compare.record {
      for index in 1..<count where registers[index].strictlyEquals(registers[index - 1], in: world)
      {
        equal += 1
      }
    }
    return [sum, Double(objects), Double(equal)]
  }

  func row(count: Int) -> [String] {
    [title, "\(size)", "\(stride)"]
      + [build, move, sumNumbers, countObjects, compare].map { $0.perItem(count) }
  }
}
