import CryptoKit
import Foundation

/// One results file for the repo's conformance report: the shape `script/conformance` reads,
/// written to the package's `.build/conformance/`. It carries what
/// `Templates/Conformance/ConformanceResult.swift` writes, plus the errors, the skips and
/// their reasons, and the errata applied.
struct ResultRecord: Codable, Equatable {
  var area: String
  /// The cases checked against an erratum's correction instead of upstream's expectation.
  var errata: Int
  var errors: Int
  var expectedFailures: Int
  var name: String
  var package: String
  var passing: Int
  var path: String
  var revision: String
  var skipReasons: [String: Int]
  var skipped: Int
  /// The browser-specs shortname of the spec the row measures; left out of the file when nil.
  var spec: String?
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
    name = row.name
    self.package = package
    passing = tally.passing
    path = row.path
    self.revision = revision
    skipReasons = tally.skipReasons
    skipped = tally.skipped
    spec = row.spec
    suite = row.suite
    total = tally.total
    upstreamTotal = tally.total + tally.skipped
  }

  /// Writes `<name> <path>-<digest>.json` into the folder.
  func write(to folder: URL) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try encoder.encode(self).write(to: folder.appending(path: "\(fileName).json"), options: .atomic)
  }

  /// The name and path with every character other than an ASCII letter or digit as a hyphen,
  /// for people, then a digest of the exact name and path, so that two paths that read the same
  /// that way (`4K+1/a.html` and `4K-1/a.html`) do not overwrite each other's result. The same
  /// as the template's, so a ported ratchet replaces its old file.
  var fileName: String {
    let text = "\(name) \(path)"
    let readable = String(
      text.lowercased().prefix(180).map { $0.isASCII && ($0.isLetter || $0.isNumber) ? $0 : "-" })
    let digest = SHA256.hash(data: Data(text.utf8)).prefix(8)
    return readable + "-" + digest.map { String(format: "%02x", $0) }.joined()
  }
}
