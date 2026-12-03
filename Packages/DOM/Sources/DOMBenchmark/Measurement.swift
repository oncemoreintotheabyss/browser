/// The best time for each job across several rounds, and the answers the
/// candidate gave, so candidates can be checked against each other.
struct Measurement {
  var title: String
  var bytesPerNode: Int
  var build = Duration.seconds(1_000)
  var matchName = Duration.seconds(1_000)
  var matchClassName = Duration.seconds(1_000)
  var walkToRoot = Duration.seconds(1_000)
  var rotate = Duration.seconds(1_000)
  var teardown = Duration.seconds(1_000)
  var answers: [Int] = []

  static func measure<Subject: Candidate>(
    _ subject: Subject.Type,
    workload: Workload,
    rounds: Int
  ) -> Measurement {
    var measurement = Measurement(title: subject.title, bytesPerNode: subject.bytesPerNode)
    let clock = ContinuousClock()
    for _ in 0..<rounds {
      var candidate: Subject? = Subject()
      var answers: [Int] = []
      measurement.build = min(measurement.build, clock.measure { candidate?.build(workload) })
      measurement.matchName = min(
        measurement.matchName,
        clock.measure { answers.append(candidate?.countElements(named: 3) ?? 0) }
      )
      measurement.matchClassName = min(
        measurement.matchClassName,
        clock.measure { answers.append(candidate?.countElements(withClassName: 7) ?? 0) }
      )
      measurement.walkToRoot = min(
        measurement.walkToRoot,
        clock.measure { answers.append(candidate?.sumOfDepths() ?? 0) }
      )
      measurement.rotate = min(
        measurement.rotate,
        clock.measure { answers.append(candidate?.rotateChildren(ofElementsNamed: 5) ?? 0) }
      )
      answers.append(candidate?.countElements(named: 3) ?? 0)
      measurement.teardown = min(measurement.teardown, clock.measure { candidate = nil })
      measurement.answers = answers
    }
    return measurement
  }

  func row(nodeCount: Int) -> String {
    let jobs = [build, matchName, matchClassName, walkToRoot, rotate, teardown]
    let cells = jobs.map { Self.nanosecondsPerNode($0, nodeCount: nodeCount) }
    return "| \(title) | \(bytesPerNode) | " + cells.joined(separator: " | ") + " |"
  }

  private static func nanosecondsPerNode(_ duration: Duration, nodeCount: Int) -> String {
    let components = duration.components
    let nanoseconds =
      Double(components.seconds) * 1e9 + Double(components.attoseconds) / 1e9
    let tenths = (nanoseconds / Double(nodeCount) * 10).rounded()
    return "\(Int(tenths) / 10).\(Int(tenths) % 10)"
  }
}
