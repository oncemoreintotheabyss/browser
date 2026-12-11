import Foundation
import Testing
import TextEncoding
import WPTSubtests

/// The web-platform-tests legacy multi-byte encoding tests
/// (`encoding/legacy-mb-*/*/*-encode-{form,href}*.html`).
///
/// Upstream submits a form or sets a link's `href` in a page of the encoding
/// and reads the percent-encoded query back. Here each subtest's code point is
/// run through the "encode" hook, which is what both paths call to turn text
/// into bytes, and the bytes are compared with the ones upstream expects. The
/// subtests and their expectations come from running the upstream file with
/// WPTSubtests, so its own reference encoder decides what is expected.
@Suite struct WPTLegacyMultiByteEncodeTests {
  static let paths: [String] = WPTFilesRun.paths.filter { $0.contains("-encode-") }.sorted()

  @Test func thereAreFiles() {
    #expect(!Self.paths.isEmpty)
  }

  @Test(arguments: paths)
  func encodes(path: String) throws {
    let file = WPTTestFile(path: path, suiteFolder: WPTNotRunYetTests.directory.suiteFolder)
    let count = try WPTSubtestCounter().count(file)
    #expect(count.isExact, "\(path): \(count.reasons)")
    let encoding = try #require(Encoding(label: try Self.charset(of: path)))

    let results = try count.names.map { name in
      let subtest = try #require(WPTEncodeSubtest(name: name), "\(path): \(name)")
      let actual = encoding.encode(String(subtest.scalar))
      return ConformanceCaseResult(
        name: name,
        failure: actual == subtest.expected ? nil : "got \(actual)"
      )
    }
    try ConformanceRatchet(upstream: path).check(results)
  }

  /// The page's encoding: the `charset` its `.headers` file has the server
  /// send in `Content-Type`, which a browser obeys over `<meta charset>`.
  private static func charset(of path: String) throws -> String {
    let url = WPTNotRunYetTests.directory.suiteFolder.appending(path: "\(path).headers")
    let headers = try String(contentsOf: url, encoding: .utf8)
    let contentType = headers.split(separator: "\n").first {
      $0.lowercased().hasPrefix("content-type:")
    }
    let parameter = contentType?.split(separator: ";").first {
      $0.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("charset=")
    }
    let value = parameter?.split(separator: "=", maxSplits: 1).last
    return try #require(value.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) })
  }
}
