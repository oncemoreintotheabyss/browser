import Foundation
import WPTSubtests

/// The web-platform-tests files whose cases are ported to `Tests/Fixtures/` and run by hand,
/// reported to the conformance report under the files they came from: one result per file,
/// in the row named after its directory ("wpt content-security-policy"), against the subtests
/// the file has upstream.
enum PortedFiles {
  /// The fixtures that list ported cases, each case or group naming its upstream `file`.
  static let fixtures = [
    "content-security-policy/inline.json",
    "content-security-policy/requests.json",
    "permissions-policy/frame-policy.json",
    "permissions-policy/header-policy.json",
    "permissions-policy/nested-header-policy.json",
  ]

  /// Every upstream file a fixture ports cases from. A fixture group may name a directory
  /// instead (`content-security-policy/img-src/`), its cases each named after a file in it.
  static let paths: Set<String> = {
    var paths: Set<String> = []
    for fixture in fixtures {
      guard let data = try? Data(contentsOf: Suite.fixture(fixture)),
        let json = try? JSONSerialization.jsonObject(with: data)
      else { continue }
      collectFiles(in: json, into: &paths)
    }
    return paths.filter { !$0.hasSuffix("/") }  // The directories themselves are not files.
  }()

  /// The upstream file (or directory) a case name belongs to: the name up to the first `: `,
  /// which is the whole name for a case named after its file.
  static func file(named name: String) -> String {
    name.components(separatedBy: ": ").first ?? name
  }

  /// Writes a result per upstream file of `outcomes`. A file's upstream total is what the
  /// counter finds in it, or how many cases ran from it when that is more (a case run once per
  /// delivery, header and `<meta>`).
  static func report(_ outcomes: [Outcome]) throws {
    let byFile = Dictionary(grouping: outcomes) { file(named: $0.name) }
    for (path, fileOutcomes) in byFile {
      let directory = path.split(separator: "/").first.map(String.init) ?? path
      let passing = fileOutcomes.count { $0.passed }
      try ConformanceResult(
        name: "wpt \(directory)",
        area: .networking,
        suite: "wpt",
        path: path,
        passing: passing,
        total: fileOutcomes.count,
        upstreamTotal: max(try upstreamCount(of: path), fileOutcomes.count),
        expectedFailures: fileOutcomes.count - passing
      ).write()
    }
  }

  private static func upstreamCount(of path: String) throws -> Int {
    let file = WPTTestFile(path: path, suiteFolder: WPTNotRunYetTests.suiteFolder)
    return try WPTSubtestCounter().count(file).count
  }

  private static func collectFiles(in json: Any, into paths: inout Set<String>) {
    if let object = json as? [String: Any] {
      if let file = object["file"] as? String { paths.insert(Self.file(named: file)) }
      if let directory = object["file"] as? String, directory.hasSuffix("/"),
        let cases = object["cases"] as? [[String: Any]]
      {
        for testCase in cases {
          guard let name = testCase["name"] as? String else { continue }
          paths.insert(directory + Self.file(named: name))
        }
      }
      for value in object.values { collectFiles(in: value, into: &paths) }
    } else if let array = json as? [Any] {
      for value in array { collectFiles(in: value, into: &paths) }
    }
  }
}
