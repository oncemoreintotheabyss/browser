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
  /// The files run here: every `-encode-` file but the ones ported by hand
  /// into `Tests/Fixtures/WPTEncode/`, which are not built from names.
  static let paths: [String] = {
    let ported = Set(
      WPTPortedEncodeTests.fixturePaths.map {
        String($0.dropFirst("WPTEncode/".count).dropLast(".json".count))
      })
    return WPTFilesRun.paths.filter { $0.contains("-encode-") && !ported.contains($0) }.sorted()
  }()

  @Test func thereAreFiles() {
    #expect(!Self.paths.isEmpty)
  }

  @Test(arguments: paths)
  func encodes(path: String) throws {
    let file = WPTTestFile(
      path: path, suiteFolder: WPTNotRunYetTests.directory.suiteFolder,
      fetchedFolders: WPTNotRunYetTests.fetchedFolders)
    let count = try WPTSubtestCounter().count(file)
    #expect(count.isExact, "\(path): \(count.reasons)")
    let encoding = try #require(Encoding(label: try Self.charset(of: path)))

    let results = try count.names.map { name in
      let subtest = try #require(WPTEncodeSubtest(name: name), "\(path): \(name)")
      let actual = encoding.encode(String(subtest.scalar))
      let isEqual = Self.normalized(actual, encoding) == Self.normalized(subtest.expected, encoding)
      return ConformanceCaseResult(name: name, failure: isEqual ? nil : "got \(actual)")
    }
    try ConformanceRatchet(upstream: path).check(results)
  }

  /// Upstream's `normalizeStr` for ISO-2022-JP (in `iso2022jp-encoder.js`)
  /// drops a final escape back to ASCII from both sides, since some pages
  /// expect it and some do not. The error pages replace `normalizeStr`, but
  /// a character reference never ends in an escape, so dropping it there too
  /// changes nothing.
  private static func normalized(_ bytes: [UInt8], _ encoding: Encoding) -> [UInt8] {
    let escapeToASCII: [UInt8] = [0x1B, 0x28, 0x42]
    guard encoding == .iso2022JP, bytes.reversed().starts(with: escapeToASCII.reversed()) else {
      return bytes
    }
    return Array(bytes.dropLast(escapeToASCII.count))
  }

  /// The page's encoding: the `charset` its `.headers` file has the server
  /// send in `Content-Type`, which a browser obeys over `<meta charset>`, or
  /// the `<meta charset>` of a page without one.
  private static func charset(of path: String) throws -> String {
    let page = WPTNotRunYetTests.directory.suiteFolder.appending(path: path)
    let url = page.appendingPathExtension("headers")
    guard FileManager.default.fileExists(atPath: url.path) else {
      return try WPTSpanFile.charset(in: Fixtures.bytes(at: page))
    }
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
