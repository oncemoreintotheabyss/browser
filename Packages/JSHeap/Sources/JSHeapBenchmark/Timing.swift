import Darwin

/// The best of several timings of one job, and helpers to print it.
struct Timing {
  var best = Duration.seconds(1_000)

  mutating func record(_ job: () -> Void) {
    best = min(best, ContinuousClock().measure(job))
  }

  /// Nanoseconds per item, to one decimal place.
  func perItem(_ count: Int) -> String {
    let components = best.components
    let nanoseconds = Double(components.seconds) * 1e9 + Double(components.attoseconds) / 1e9
    return oneDecimal(nanoseconds / Double(count))
  }
}

func oneDecimal(_ value: Double) -> String {
  let tenths = Int((value * 10).rounded())
  return "\(tenths / 10).\(abs(tenths % 10))"
}

/// Bytes the default malloc zone has handed out and not had back.
func bytesInUse() -> Int {
  var statistics = malloc_statistics_t()
  malloc_zone_statistics(nil, &statistics)
  return Int(statistics.size_in_use)
}

/// A small deterministic generator, so every candidate sees the same workload
/// on every run.
struct SplitMix {
  var state: UInt64

  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var mixed = state
    mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    return mixed ^ (mixed >> 31)
  }

  mutating func below(_ bound: Int) -> Int {
    Int(next() % UInt64(bound))
  }
}

/// Prints a Markdown table with the first column left-aligned and the rest
/// right-aligned.
func printTable(header: [String], rows: [[String]]) {
  print("| " + header.joined(separator: " | ") + " |")
  print("|---" + String(repeating: "|---:", count: header.count - 1) + "|")
  for row in rows {
    print("| " + row.joined(separator: " | ") + " |")
  }
  print()
}

/// Keeps a result alive so the optimizer cannot delete the work behind it.
@inline(never)
func consume<T>(_ value: T) {
  withExtendedLifetime(value) {}
}
