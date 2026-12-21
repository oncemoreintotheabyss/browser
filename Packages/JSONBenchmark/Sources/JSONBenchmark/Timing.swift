/// The times of several runs of one job: their median and their spread.
public struct Timing: Sendable {
  public var durations: [Duration]

  public init(durations: [Duration]) {
    self.durations = durations.sorted()
  }

  /// Runs `job` `warmUps` times untimed, then `rounds` times on the continuous clock.
  public static func measure(warmUps: Int, rounds: Int, _ job: () throws -> Void) rethrows
    -> Timing
  {
    for _ in 0..<warmUps {
      try job()
    }
    let clock = ContinuousClock()
    var durations: [Duration] = []
    for _ in 0..<rounds {
      let start = clock.now
      try job()
      durations.append(clock.now - start)
    }
    return Timing(durations: durations)
  }

  public var median: Duration {
    let middle = durations.count / 2
    if durations.count % 2 == 1 { return durations[middle] }
    return (durations[middle - 1] + durations[middle]) / 2
  }

  public var fastest: Duration { durations.first ?? .zero }

  public var slowest: Duration { durations.last ?? .zero }

  /// Milliseconds with two decimals, for the report.
  public static func milliseconds(_ duration: Duration) -> String {
    let components = duration.components
    let milliseconds =
      Double(components.seconds) * 1_000 + Double(components.attoseconds) / 1e15
    let hundredths = Int((milliseconds * 100).rounded())
    let fraction = hundredths % 100
    return "\(hundredths / 100).\(fraction < 10 ? "0" : "")\(fraction)"
  }
}
