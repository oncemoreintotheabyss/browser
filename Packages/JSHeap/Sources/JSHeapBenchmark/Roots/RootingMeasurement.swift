/// Times a loop that calls a two-allocation built-in and keeps the most
/// recent results in registers, as an interpreter would, then checks that
/// every result the registers still hold is intact.
struct RootingMeasurement {
  static let resultRegisters = 1_024
  /// Odd, so collections fall between a built-in's two allocations as often
  /// as before its first; often enough that the last 1,024 calls see some.
  static let collectionInterval = 1_001

  var title: String
  var call = Timing()
  var intact = 0

  static func measure<Builtin: PairBuiltin>(
    _ builtin: Builtin.Type,
    calls: Int,
    rounds: Int
  ) -> RootingMeasurement {
    var measurement = RootingMeasurement(title: builtin.title)
    for _ in 0..<rounds {
      var heap = RootingHeap(
        registerCount: resultRegisters + 1,
        trigger: builtin.trigger,
        interval: collectionInterval
      )
      measurement.call.record {
        for serial in 0..<calls {
          heap.registers[serial % resultRegisters] = Builtin.call(&heap, serial: Double(serial))
          heap.safepoint()
        }
      }
      measurement.intact = intactResults(heap, calls: calls)
    }
    return measurement
  }

  /// How many of the result registers hold the pair the last call for that
  /// register made.
  private static func intactResults(_ heap: borrowing RootingHeap, calls: Int) -> Int {
    var intact = 0
    for register in 0..<resultRegisters {
      let last = calls - 1 - (calls - 1 - register) % resultRegisters
      let serial = Double(last)
      let first = heap.registers[register]
      let second = heap.slot(1, of: first)
      if heap.slot(0, of: first) == IndexValue.number(serial),
        heap.slot(0, of: second) == IndexValue.number(serial + 0.5)
      {
        intact += 1
      }
    }
    return intact
  }

  func row(calls: Int) -> [String] {
    [title, call.perItem(calls), "\(intact) of \(Self.resultRegisters)"]
  }
}
