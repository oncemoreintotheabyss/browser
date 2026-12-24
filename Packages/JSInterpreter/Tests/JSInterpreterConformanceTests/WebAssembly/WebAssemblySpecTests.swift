import ConformanceRunner
import Foundation
import Testing

/// The WebAssembly specification's own tests, `test/core` of WebAssembly/spec, as fetched by
/// `script/bootstrap` into `Suites/wasm-spec`. There is no WebAssembly package yet, so every
/// assertion of every script is skipped, named by its number.
@Suite struct WebAssemblySpecTests {
  static let suiteFolder = Test262.packageRoot.appending(path: "Suites/wasm-spec")

  /// Every `.wast` script below `test/core`, relative to the suite folder, sorted.
  static func scriptPaths() throws -> [String] {
    let core = suiteFolder.appending(path: "test/core").path(percentEncoded: false)
    let subpaths = try FileManager.default.subpathsOfDirectory(atPath: core)
    return subpaths.filter { $0.hasSuffix(".wast") }.map { "test/core/\($0)" }.sorted()
  }

  @Test func reportsEveryScriptAsNotRunYet() throws {
    let paths = try Self.scriptPaths()

    #expect(!paths.isEmpty, "Run script/bootstrap to fetch the WebAssembly spec tests.")
    let folders = PackageFolders(package: Test262.packageRoot)
    for path in paths {
      let source = try Data(contentsOf: Self.suiteFolder.appending(path: path))
      // A script with no assertion still checks that its modules are valid.
      let assertions = max(1, WastAssertionCounter.count(in: Array(source)))
      let outcomes = (1...assertions).map { number in
        CaseResult(id: "assertion \(number)", outcome: .skip(.needsFeature("WebAssembly")))
      }
      let ratchet = Ratchet(
        row: ReportRow(
          name: "WebAssembly spec core", area: .javaScript, suite: "wasm-spec", path: path,
          spec: "wasm-core-2"),
        folders: folders)
      try ratchet.check(outcomes)
    }
  }
}
