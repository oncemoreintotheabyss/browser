import ConformanceRunner
import Foundation
import Testing

/// The upstream errata of a web-platform-tests page,
/// `Tests/UpstreamErrata/wpt/<path>.json`, as `Ratchet.run` applies them: a
/// case upstream gets wrong must fail as upstream states it. A page cannot be
/// run with a correction, so the case is then skipped; a test of our own
/// checks what is correct.
struct WPTPageErrata {
  private let errata: [Erratum]

  var count: Int { errata.count }

  init(of row: ReportRow) throws {
    let list = ConformanceRatchet.folders.upstreamErrataList(for: row)
    guard FileManager.default.fileExists(atPath: list.path(percentEncoded: false)) else {
      errata = []
      return
    }
    errata = try JSONDecoder().decode([Erratum].self, from: Data(contentsOf: list))
  }

  func applied(to results: [CaseResult], sourceLocation: SourceLocation) -> [CaseResult] {
    var results = results
    for erratum in errata {
      guard let index = results.firstIndex(where: { $0.id == erratum.id }) else {
        Issue.record("An erratum names no case: \(erratum.id)", sourceLocation: sourceLocation)
        continue
      }
      if results[index].outcome == .pass {
        Issue.record(
          "\(erratum.id) passes as upstream states it: upstream now agrees, delete the erratum",
          sourceLocation: sourceLocation)
        continue
      }
      results[index].outcome = .skip(
        .other("upstream is wrong, and the correction cannot be stated"))
    }
    return results
  }
}
