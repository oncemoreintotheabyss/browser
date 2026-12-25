import ConformanceRunner
import Foundation
import Testing

/// One case of an upstream test file and whether it passed. It shadows ConformanceRunner's
/// `Outcome` in this target; `CaseResult` turns it into one.
struct Outcome {
  var name: String
  var passed: Bool

  var result: CaseResult {
    CaseResult(
      id: name,
      outcome: passed ? .pass : .fail(expected: "what upstream asserts", actual: "something else"))
  }
}

/// The conformance ratchet, on ConformanceRunner, whose `Ratchet` this shadows in this target:
/// each upstream test file has a list of the cases expected to fail in `Tests/ExpectedFailures/`,
/// at its path in `Suites/` plus `.txt`. A missing list means no expected failures. A failure not
/// on the list fails the run, and so does a listed case that passes, so the lists only shrink.
///
/// `CONFORMANCE_RATCHET=tighten` drops the cases that pass from the lists, and
/// `CONFORMANCE_RATCHET=record` rewrites them; check that the diff only removes lines.
struct Ratchet {
  static let folders = PackageFolders(package: Suite.package)

  /// The row of the repo's conformance report, such as `structured-field-tests`.
  let name: String

  /// The suite's folder in `Suites/`, such as `structured-field-tests`.
  let suite: String

  /// The upstream file inside the suite, such as `list.json`. Every case of it is run.
  let path: String

  /// Checks every case's outcome and reports the counts.
  func check(_ outcomes: [Outcome], sourceLocation: SourceLocation = #_sourceLocation) throws {
    try check(outcomes.map(\.result), sourceLocation: sourceLocation)
  }

  /// Checks cases already made, such as a hand-ported file's padded ones.
  func check(_ results: [CaseResult], sourceLocation: SourceLocation = #_sourceLocation) throws {
    // A tentative web-platform-tests file is left out of the site's Standard percentage.
    let standing = suite == "wpt" ? CaseStanding(webPlatformTestPath: path) : nil
    let row = ReportRow(
      name: name, area: .networking, suite: suite, path: path, spec: spec, standing: standing)
    try ConformanceRunner.Ratchet(row: row, folders: Self.folders)
      .check(results, sourceLocation: sourceLocation)
  }

  /// The browser-specs shortname of the spec the file checks: a web-platform-tests file's
  /// directory's, and none for structured-field-tests, whose RFC browser-specs does not list.
  var spec: String? {
    guard suite == "wpt", let directory = path.split(separator: "/").first else { return nil }
    return Self.spec(ofDirectory: String(directory))
  }

  /// The browser-specs shortname of the spec a web-platform-tests directory checks, as its
  /// `META.yml` names it: X-Frame-Options is part of HTML. browser-specs lists no spec for
  /// `https-upgrades`.
  static func spec(ofDirectory directory: String) -> String? {
    switch directory {
    case "content-security-policy": "CSP3"
    case "document-policy": "document-policy"
    case "hsts": "rfc6797"
    case "mixed-content": "mixed-content"
    case "permissions-policy": "permissions-policy-1"
    case "sanitizer-api": "sanitizer-api"
    case "secure-contexts": "secure-contexts"
    case "trusted-types": "trusted-types"
    case "upgrade-insecure-requests": "upgrade-insecure-requests"
    case "x-frame-options": "html"
    default: nil
    }
  }
}
