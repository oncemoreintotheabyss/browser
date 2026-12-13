import Foundation

/// The line `testharnessreport.js` writes to the console when the harness completes, and
/// the results it carries.
struct ReportedResults: Decodable {
  /// What the line starts with, which no page writes by accident.
  static let marker = "\u{1}testharness-results "

  struct ReportedTest: Decodable {
    let name: String
    let status: Int
    let message: String?
  }

  let status: Int
  let message: String?
  let tests: [ReportedTest]

  /// The results on a console line, or nil when the line is not the report.
  init?(line: String) {
    guard line.hasPrefix(Self.marker) else { return nil }
    let json = Data(line.dropFirst(Self.marker.count).utf8)
    guard let decoded = try? JSONDecoder().decode(Self.self, from: json) else { return nil }
    self = decoded
  }

  var subtests: [TestharnessResults.Subtest] {
    tests.map { test in
      TestharnessResults.Subtest(
        name: test.name,
        status: TestharnessResults.SubtestStatus(rawValue: test.status) ?? .fail,
        message: test.message)
    }
  }
}
