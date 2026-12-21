import ConformanceRunner
import Foundation
import Testing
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
    "x-frame-options/frames.json",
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

  /// Checks and reports `outcomes` a ratchet per upstream file, its list at
  /// `Tests/ExpectedFailures/wpt/<file>.txt`. The cases keep the fixtures' names, which are not
  /// upstream's, so each file's are padded with skips up to the subtests the counter finds in
  /// it (a file can have more cases than that: one run once per delivery, header and `<meta>`).
  static func check(
    _ outcomes: [Outcome], sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let byFile = Dictionary(grouping: outcomes) { file(named: $0.name) }
    for (path, fileOutcomes) in byFile.sorted(by: { $0.key < $1.key }) {
      let directory = path.split(separator: "/").first.map(String.init) ?? path
      let file = WPTTestFile(
        path: path, suiteFolder: WPTNotRunYetTests.suiteFolder,
        fetchedFolders: WPTNotRunYetTests.fetchedFolders)
      let results = try WPTPortedFile(file: file).padded(
        fileOutcomes.map(\.result), notPorted: .other("not ported"))
      try Ratchet(name: "wpt \(directory)", suite: "wpt", path: path)
        .check(results, sourceLocation: sourceLocation)
    }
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
