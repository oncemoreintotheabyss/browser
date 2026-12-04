/// The best of several timings of one job.
struct Timing {
  var best = Duration.seconds(1_000)

  mutating func record(_ job: () -> Void) {
    best = min(best, ContinuousClock().measure(job))
  }

  var milliseconds: Double {
    let components = best.components
    return Double(components.seconds) * 1e3 + Double(components.attoseconds) / 1e15
  }

  /// Nanoseconds per item, to one decimal place.
  func perItem(_ count: Int) -> String {
    oneDecimal(milliseconds * 1e6 / Double(count))
  }
}

func oneDecimal(_ value: Double) -> String {
  let tenths = Int((value * 10).rounded())
  return "\(tenths / 10).\(abs(tenths % 10))"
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
