import Foundation
import Testing

/// The conformance ratchet: for each upstream directory, the tests known to fail, one file name per
/// line in `Tests/ExpectedFailures/<directory>.txt`. A failure that is not listed and a listed
/// test that passes are both test failures, so the lists only shrink.
/// `JSREGEXP_RECORD_EXPECTED_FAILURES=1 script/test` rewrites them.
enum ExpectedFailures {
  static let packageRoot = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent()

  private static var isRecording: Bool {
    ProcessInfo.processInfo.environment["JSREGEXP_RECORD_EXPECTED_FAILURES"] != nil
  }

  private static func url(for directory: String) -> URL {
    packageRoot.appending(path: "Tests/ExpectedFailures").appending(path: directory + ".txt")
  }

  /// How many tests the list for `directory` names.
  static func count(in directory: String) -> Int {
    let text = (try? String(contentsOf: url(for: directory), encoding: .utf8)) ?? ""
    return text.split(separator: "\n").count
  }

  /// Checks `failures` (file name to reason) for `directory` against its list, and records an
  /// issue for every difference. Returns the number of failures.
  @discardableResult
  static func check(_ failures: [String: String], in directory: String) throws -> Int {
    let url = url(for: directory)
    if isRecording {
      try write(failures.keys.sorted(), to: url)
    }
    let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    let expected = Set(text.split(separator: "\n").map(String.init))
    for (file, reason) in failures.sorted(by: { $0.key < $1.key }) where !expected.contains(file) {
      Issue.record("\(directory)/\(file) failed and is not in the expected failures: \(reason)")
    }
    for file in expected.subtracting(failures.keys).sorted() {
      Issue.record("\(directory)/\(file) is in the expected failures and passed")
    }
    return failures.count
  }

  private static func write(_ files: [String], to url: URL) throws {
    guard !files.isEmpty else {
      try? FileManager.default.removeItem(at: url)
      return
    }
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try files.map { $0 + "\n" }.joined().write(to: url, atomically: true, encoding: .utf8)
  }
}
