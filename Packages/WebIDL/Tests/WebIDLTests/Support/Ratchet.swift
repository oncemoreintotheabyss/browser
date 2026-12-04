import Foundation
import Testing

/// A conformance ratchet: the cases expected to fail are listed one per line in a file in
/// `Tests/ExpectedFailures/`, a case that fails and is not listed fails the test, and so does a
/// listed case that passes.
///
/// After making cases pass, run `WEBIDL_TIGHTEN_RATCHET=1 script/test` to drop them from the
/// lists.
struct Ratchet {
  /// The list's file name, such as `wpt-interfaces-parse.txt`.
  let name: String

  private var url: URL {
    Fixture.testsRoot.appending(path: "ExpectedFailures").appending(path: name)
  }

  func expectedFailures() throws -> Set<String> {
    guard FileManager.default.fileExists(atPath: url.path) else { return [] }
    let text = try String(contentsOf: url, encoding: .utf8)
    return Set(text.split(separator: "\n").map(String.init))
  }

  /// Checks `failing` against the list, given every case's name in `all`.
  func expectHolds(failing: Set<String>, all: [String]) throws {
    let environment = ProcessInfo.processInfo.environment
    if environment["WEBIDL_RECORD_FIXTURES"] != nil
      && !FileManager.default.fileExists(atPath: url.path)
    {
      try write(failing)
    }
    let expected = try expectedFailures()
    let unexpectedFailures = failing.subtracting(expected).sorted()
    let unexpectedPasses = expected.subtracting(failing).sorted()
    #expect(unexpectedFailures.isEmpty, "\(name): not expected to fail: \(unexpectedFailures)")
    if ProcessInfo.processInfo.environment["WEBIDL_TIGHTEN_RATCHET"] != nil {
      try write(expected.intersection(failing))
    } else {
      #expect(
        unexpectedPasses.isEmpty, "\(name): passing, remove from the list: \(unexpectedPasses)")
    }
    if all.isEmpty {
      print("\(name): \(failing.count) failing")
    } else {
      print("\(name): \(all.count - failing.count) / \(all.count) passing")
    }
  }

  private func write(_ names: Set<String>) throws {
    let text = names.sorted().map { $0 + "\n" }.joined()
    try text.write(to: url, atomically: true, encoding: .utf8)
  }
}

/// The upstream suites `script/bootstrap` links into `Suites/`.
enum Suite {
  static let root = Fixture.testsRoot.deletingLastPathComponent().appending(path: "Suites")

  /// The files in `folder` below `Suites/` whose names end with `suffix`, sorted by name.
  static func files(in folder: String, suffix: String) throws -> [URL] {
    let url = root.appending(path: folder)
    let names = try FileManager.default.contentsOfDirectory(atPath: url.path)
    return names.filter { $0.hasSuffix(suffix) }.sorted().map { url.appending(path: $0) }
  }

  static func text(of url: URL) throws -> String {
    try #require(String(validating: try Data(contentsOf: url), as: UTF8.self))
  }
}
