import Foundation
import Testing

/// The conformance ratchet: each upstream folder has a list of the cases expected to fail in
/// `Tests/ExpectedFailures/<folder>.txt`. A missing list means none. A failure not on the list
/// fails the run, and so does a listed case that passes, so the lists only shrink.
///
/// Set `QPACK_UPDATE_EXPECTED_FAILURES` to rewrite the lists instead of checking them; check
/// that the diff only removes lines.
struct Ratchet {
  static let isUpdating =
    ProcessInfo.processInfo.environment["QPACK_UPDATE_EXPECTED_FAILURES"] != nil

  /// The folder in qifs, such as `encoded/qpack-06/f5`.
  let folder: String

  var listURL: URL { Paths.package.appending(path: "Tests/ExpectedFailures/\(folder).txt") }

  func check(_ outcomes: [(name: String, passed: Bool)]) throws {
    let failures = outcomes.filter { !$0.passed }.map(\.name)
    let expected = read()
    try ConformanceResult(
      name: "qifs",
      area: .networking,
      suite: "qifs",
      path: folder,
      passing: outcomes.count - failures.count,
      total: outcomes.count,
      // Every encoded file in the folder runs. The `examples` folder is left out
      // (see `QIFSConformanceTests`): its QIF does not hold what it encodes.
      upstreamTotal: outcomes.count,
      expectedFailures: expected.count
    ).write()
    if Self.isUpdating {
      try write(failures)
      return
    }
    for name in failures where !expected.contains(name) {
      Issue.record("\(folder): unexpected failure: \(name)")
    }
    let passing = Set(outcomes.filter(\.passed).map(\.name))
    for name in expected.sorted() where passing.contains(name) {
      Issue.record("\(folder): unexpected pass, remove it from the list: \(name)")
    }
  }

  private func read() -> Set<String> {
    guard let text = try? String(contentsOf: listURL, encoding: .utf8) else { return [] }
    return Set(text.split(separator: "\n").map(String.init))
  }

  private func write(_ failures: [String]) throws {
    guard !failures.isEmpty else {
      try? FileManager.default.removeItem(at: listURL)
      return
    }
    try FileManager.default.createDirectory(
      at: listURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try (failures.joined(separator: "\n") + "\n").write(
      to: listURL, atomically: true, encoding: .utf8)
  }
}
