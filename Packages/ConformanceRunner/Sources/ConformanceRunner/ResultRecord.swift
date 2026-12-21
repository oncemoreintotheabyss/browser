import CryptoKit
import Foundation

/// One results file for the conformance site, committed in the package's
/// `Tests/ConformanceResults/`: the row, its counts, the errors, the skips and their reasons, and
/// the errata applied.
struct ResultRecord: Codable, Equatable {
  var area: String
  /// The cases checked against an erratum's correction instead of upstream's expectation.
  var errata: Int
  var errors: Int
  var expectedFailures: Int
  /// True for a row of tests written in this repo, which the site marks; left out of the file
  /// for an upstream suite's row.
  var homeGrown: Bool?
  var name: String
  var package: String
  var passing: Int
  var path: String
  var revision: String
  var skipReasons: [String: Int]
  var skipped: Int
  /// The browser-specs shortname of the spec the row measures; left out of the file when nil.
  var spec: String?
  /// The cases whose standing differs from the spec's, by standing (`proposal`, `tentative`),
  /// also counted in the row's own counts; left out of the file when there are none.
  var standings: [String: StandingCounts]?
  var suite: String
  /// The cases run: passing, failing, and errors.
  var total: Int
  /// Every case the upstream file has: the cases run and the cases skipped.
  var upstreamTotal: Int

  init(
    row: ReportRow, tally: Tally, errata: Int = 0, expectedFailures: Int, package: String,
    revision: String
  ) {
    area = row.area.rawValue
    self.errata = errata
    errors = tally.errors
    self.expectedFailures = expectedFailures
    homeGrown = row.isHomeGrown ? true : nil
    name = row.name
    self.package = package
    passing = tally.passing
    path = row.path
    self.revision = revision
    skipReasons = tally.skipReasons
    skipped = tally.skipped
    spec = row.spec
    standings =
      tally.standings.isEmpty
      ? nil : Dictionary(uniqueKeysWithValues: tally.standings.map { ($0.key.rawValue, $0.value) })
    suite = row.suite
    total = tally.total
    upstreamTotal = tally.total + tally.skipped
  }

  /// Writes `<name> <path>-<digest>.json` into the folder.
  func write(to folder: URL) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try encoder.encode(self).write(to: file(in: folder), options: .atomic)
  }

  /// The record this one's file in the folder holds, or nil when there is no such file.
  func committed(in folder: URL) throws -> ResultRecord? {
    let file = file(in: folder)
    guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else {
      return nil
    }
    return try JSONDecoder().decode(ResultRecord.self, from: Data(contentsOf: file))
  }

  func file(in folder: URL) -> URL {
    folder.appending(path: "\(fileName).json")
  }

  /// The name and path with every character other than an ASCII letter or digit as a hyphen,
  /// for people, then a digest of the exact name and path, so that two paths that read the same
  /// that way (`4K+1/a.html` and `4K-1/a.html`) do not overwrite each other's result. The same
  /// as the retired `ConformanceResult` template's, so a ported ratchet replaced its old file.
  var fileName: String {
    let text = "\(name) \(path)"
    let readable = String(
      text.lowercased().prefix(180).map { $0.isASCII && ($0.isLetter || $0.isNumber) ? $0 : "-" })
    let digest = SHA256.hash(data: Data(text.utf8)).prefix(8)
    return readable + "-" + digest.map { String(format: "%02x", $0) }.joined()
  }
}
