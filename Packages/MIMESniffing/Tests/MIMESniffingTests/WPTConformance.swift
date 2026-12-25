import ConformanceRunner
import Foundation
import Testing
import WPTSubtests

/// The package's conformance ratchets, on ConformanceRunner: each web-platform-tests file or
/// data file is held to its list of expected failures in `Tests/ExpectedFailures/`, and
/// reported under "Networking" (see the package's Decisions).
enum WPTConformance {
  static let folders = PackageFolders(containing: #filePath)

  static let suiteFolder = folders.suites.appending(path: "wpt")

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = ["fetch/content-type/resources", "mimesniff"]

  static let fixtures = folders.expectedFailures.deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// The row for a file, by its path in web-platform-tests: "wpt mimesniff" for every file of
  /// the MIME Sniffing Standard's directory, which names the standard by its browser-specs
  /// shortname, and the folder for any other file.
  static func row(_ path: String) -> ReportRow {
    let spec = WPTNotRunYetTests.directory
    let folder = path.split(separator: "/").dropLast().joined(separator: "/")
    let isInSpecDirectory = path.hasPrefix(spec + "/")
    let name = isInSpecDirectory ? spec : folder
    return ReportRow(
      name: "wpt \(name)", area: .networking, suite: "wpt", path: path,
      spec: isInSpecDirectory ? "mimesniff" : nil,
      // A tentative file is left out of the site's Standard percentage.
      standing: CaseStanding(webPlatformTestPath: path))
  }

  static func ratchet(_ path: String) -> Ratchet {
    Ratchet(row: row(path), folders: folders)
  }

  /// A data file, by its path in web-platform-tests, whose cases are named by `id`.
  static func dataFile<Entry: Decodable>(
    at path: String, id: @escaping (Entry) -> String
  ) -> JSONDataFile<Entry> {
    JSONDataFile(file: suiteFolder.appending(path: path), id: id)
  }

  /// Runs a file ported by hand: each upstream subtest, found by name, has the outcome of the
  /// ported case of the same name, and a subtest not ported is skipped for `reason`. A ported
  /// case upstream has no subtest for fails the test.
  static func runPorted(
    _ path: String,
    outcomes: [(name: String, outcome: Outcome)],
    sourceLocation: SourceLocation = #_sourceLocation,
    notPorted reason: (String) -> SkipReason
  ) async throws {
    let ported = numbered(outcomes)
    let file = WPTTestFile(path: path, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders)
    let results = try await ratchet(path).run(WPTSubtestCases(file: file)) { testCase in
      ported[testCase.id] ?? .skip(reason(testCase.input))
    }
    let upstream = Set(results.map(\.id))
    for name in ported.keys.sorted() where !upstream.contains(name) {
      Issue.record("\(path): no upstream subtest is named \(name)", sourceLocation: sourceLocation)
    }
  }

  /// Checks and reports only the ported subtests of a file another package runs the rest
  /// of, so that each subtest counts once: the result's upstream total is the ported ones. A
  /// ported case upstream has no subtest for fails the test.
  static func checkPortedPart(
    _ path: String,
    outcomes: [(name: String, outcome: Outcome)],
    errata: Int = 0,
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let ported = numbered(outcomes)
    let file = WPTTestFile(path: path, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders)
    let results = try WPTSubtestCases(file: file).cases().compactMap { testCase in
      ported[testCase.id].map { CaseResult(id: testCase.id, outcome: $0) }
    }
    let upstream = Set(results.map(\.id))
    for name in ported.keys.sorted() where !upstream.contains(name) {
      Issue.record("\(path): no upstream subtest is named \(name)", sourceLocation: sourceLocation)
    }
    try ratchet(path).check(results, errata: errata, sourceLocation: sourceLocation)
  }

  /// A file's upstream errata, by case ID, from `Tests/UpstreamErrata/`, for a runner that
  /// applies them itself: one whose cases are known only once they have run.
  static func errata(_ path: String) throws -> [String: Erratum] {
    let file = folders.upstreamErrataList(for: row(path))
    guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else {
      return [:]
    }
    let list = try JSONDecoder().decode([Erratum].self, from: Data(contentsOf: file))
    return Dictionary(list.map { ($0.id, $0) }) { first, _ in first }
  }

  /// The outcomes by ID, a repeated name numbered as `WPTSubtestCases` numbers it.
  private static func numbered(_ outcomes: [(name: String, outcome: Outcome)]) -> [String: Outcome]
  {
    var seen: [String: Int] = [:]
    var byID: [String: Outcome] = [:]
    for (name, outcome) in outcomes {
      let id = CaseID.oneLine(name)
      seen[id, default: 0] += 1
      let count = seen[id, default: 1]
      byID[count == 1 ? id : "\(id) (\(count))"] = outcome
    }
    return byID
  }
}
