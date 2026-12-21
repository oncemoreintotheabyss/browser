/// Parses and serializes each document with each candidate, and reports the times as a
/// Markdown table: one row per document, candidate, and job.
public struct Benchmark {
  /// One document to measure, by name.
  public struct Document {
    public var name: String
    public var text: String

    public init(name: String, text: String) {
      self.name = name
      self.text = text
    }
  }

  /// One row of the report.
  public struct Row {
    public var document: String
    public var candidate: String
    public var job: String
    public var timing: Timing
  }

  public var warmUps: Int
  public var rounds: Int

  public init(warmUps: Int = 3, rounds: Int = 15) {
    self.warmUps = warmUps
    self.rounds = rounds
  }

  public func rows(documents: [Document], candidates: [any JSONCandidate]) throws -> [Row] {
    var rows: [Row] = []
    for document in documents {
      for candidate in candidates {
        try candidate.prepare(document.text)
        let parse = try Timing.measure(warmUps: warmUps, rounds: rounds) { try candidate.parse() }
        let serialize = try Timing.measure(warmUps: warmUps, rounds: rounds) {
          _ = try candidate.serialize()
        }
        rows.append(
          Row(document: document.name, candidate: candidate.name, job: "parse", timing: parse))
        rows.append(
          Row(
            document: document.name, candidate: candidate.name, job: "serialize",
            timing: serialize))
      }
    }
    return rows
  }

  public static func report(_ rows: [Row]) -> String {
    var lines = [
      "| Document | Candidate | Job | Median (ms) | Fastest (ms) | Slowest (ms) |",
      "|---|---|---|---:|---:|---:|",
    ]
    for row in rows {
      let times = [row.timing.median, row.timing.fastest, row.timing.slowest]
        .map(Timing.milliseconds)
      lines.append(
        "| \(row.document) | \(row.candidate) | \(row.job) | " + times.joined(separator: " | ")
          + " |")
    }
    return lines.joined(separator: "\n")
  }
}
