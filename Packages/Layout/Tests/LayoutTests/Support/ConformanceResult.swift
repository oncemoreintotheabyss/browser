import CryptoKit
import Foundation

/// One row of the repo's conformance report, `project/CONFORMANCE.md`: how many tests of one
/// upstream suite file or directory pass in this package.
///
/// A conformance ratchet calls `write()` once it has counted and before it checks, so that a
/// regression is reported too. The result lands in this package's `.build/conformance/`, where
/// the repo's `script/conformance` collects it.
///
/// This file is a copy of `Templates/Conformance/ConformanceResult.swift` in the repo. Change the
/// template, not a copy: the JSON it writes is the contract, and every copy writes the same.
struct ConformanceResult {
  /// The areas the report adds up.
  enum Area: String {
    case css = "CSS"
    case html = "HTML"
    case javaScript = "JavaScript"
    case networking = "Networking"
    case text = "Text"
    case urlAndEncoding = "URL and encoding"
  }

  /// The label of the report's row, such as `html5lib-tests tokenizer`. A ratchet that runs a
  /// suite file by file writes one result per file under one name, and the report adds them up.
  var name: String

  var area: Area

  /// The suite's folder in `Suites/`, such as `wpt`. Its pinned commit is read from there.
  var suite: String

  /// The upstream file or directory inside the suite, such as `url/resources/urltestdata.json`.
  var path: String

  var passing: Int

  var total: Int

  /// How many tests the upstream suite has for the spec this row measures, whether this package
  /// runs them or not: the tests that need JavaScript, a DOM, or a network it does not have yet
  /// count here too. Equal to `total` when the ratchet runs everything. Leave it `nil` until
  /// counted; the report then calls the row a subset and never marks it complete.
  var upstreamTotal: Int?

  /// How many tests the expected-failure lists name.
  var expectedFailures: Int

  /// Writes `.build/conformance/<name> <path>-<digest>.json` in this package (see `fileName`).
  func write() throws {
    let packageFolder = Self.packageFolder
    let folder = packageFolder.appending(path: ".build/conformance")
    let record = Record(
      area: area.rawValue,
      expectedFailures: expectedFailures,
      name: name,
      package: packageFolder.lastPathComponent,
      passing: passing,
      path: path,
      revision: try revision(in: packageFolder),
      suite: suite,
      total: total,
      upstreamTotal: upstreamTotal
    )
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    let file = folder.appending(path: "\(fileName).json")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try encoder.encode(record).write(to: file, options: .atomic)
  }

  /// `script/fetch-suite` links `Suites/<suite>` to a cache folder named after the pinned commit
  /// (or version, for a suite fetched another way).
  private func revision(in packageFolder: URL) throws -> String {
    let link = packageFolder.appending(path: "Suites/\(suite)").path(percentEncoded: false)
    let destination = try FileManager.default.destinationOfSymbolicLink(atPath: link)
    return URL(filePath: destination).lastPathComponent
  }

  /// The name and path with every character other than an ASCII letter or digit as a hyphen,
  /// for people, then a digest of the exact name and path, so that two paths that read the same
  /// that way (`4K+1/a.html` and `4K-1/a.html`) do not overwrite each other's result.
  private var fileName: String {
    let text = "\(name) \(path)"
    let readable = String(
      text.lowercased().prefix(180).map { $0.isASCII && ($0.isLetter || $0.isNumber) ? $0 : "-" })
    let digest = SHA256.hash(data: Data(text.utf8)).prefix(8)
    return readable + "-" + digest.map { String(format: "%02x", $0) }.joined()
  }

  /// The folder of the nearest `Package.swift` above this file.
  private static let packageFolder: URL = {
    var folder = URL(filePath: #filePath).deletingLastPathComponent()
    while !FileManager.default.fileExists(
      atPath: folder.appending(path: "Package.swift").path(percentEncoded: false))
    {
      precondition(folder.path(percentEncoded: false) != "/", "No Package.swift above \(#filePath)")
      folder = folder.deletingLastPathComponent()
    }
    return folder
  }()

  /// The results file: the shape `script/conformance` reads.
  private struct Record: Encodable {
    var area: String
    var expectedFailures: Int
    var name: String
    var package: String
    var passing: Int
    var path: String
    var revision: String
    var suite: String
    var total: Int
    var upstreamTotal: Int?
  }
}
