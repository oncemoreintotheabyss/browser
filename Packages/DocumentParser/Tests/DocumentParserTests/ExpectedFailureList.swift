import Foundation

/// The list of tests of one upstream conformance file that are expected to fail, kept in
/// `Tests/ExpectedFailures/`: one test per line. No file means no expected failures.
struct ExpectedFailureList {
  static let packageFolder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  static let folder = packageFolder.appending(path: "Tests/ExpectedFailures")

  /// Set `DOCUMENTPARSER_UPDATE_EXPECTED_FAILURES` to rewrite the lists instead of checking
  /// them.
  static let isUpdating =
    ProcessInfo.processInfo.environment["DOCUMENTPARSER_UPDATE_EXPECTED_FAILURES"] != nil

  /// Set `DOCUMENTPARSER_SHOW_FAILURES` to print what each failing test produced instead.
  static let isShowingFailures =
    ProcessInfo.processInfo.environment["DOCUMENTPARSER_SHOW_FAILURES"] != nil

  var url: URL

  /// The list for the upstream file `fileName` of the suite folder `suitePath`, such as
  /// `html5lib-tests/tokenizer`.
  init(suitePath: String, fileName: String) {
    url = Self.folder.appending(path: suitePath).appending(path: "\(fileName).txt")
  }

  func read() -> Set<String> {
    guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
    return Set(text.split(separator: "\n").map(String.init))
  }

  func write(_ failures: [String]) throws {
    if failures.isEmpty {
      try? FileManager.default.removeItem(at: url)
      return
    }
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    let text = failures.joined(separator: "\n") + "\n"
    try text.write(to: url, atomically: true, encoding: .utf8)
  }
}
