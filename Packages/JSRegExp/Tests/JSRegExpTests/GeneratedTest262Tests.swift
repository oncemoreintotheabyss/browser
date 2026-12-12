import Foundation
import Testing

/// test262's generated regular expression tests, read from `Suites/test262` (see "Conformance" in
/// the package's `AGENT.md`).
@Suite struct GeneratedTest262Tests {
  static let directories = [
    "built-ins/RegExp/property-escapes/generated",
    "built-ins/RegExp/property-escapes/generated/strings",
    "built-ins/RegExp/unicodeSets/generated",
  ]

  private static let testRoot = ExpectedFailures.packageRoot.appending(path: "Suites/test262/test")

  @Test(arguments: directories)
  func directoryPasses(_ directory: String) async throws {
    let folder = Self.testRoot.appending(path: directory)
    let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
      .filter { $0.hasSuffix(".js") }.sorted()
    #expect(!files.isEmpty, "Run script/bootstrap to fetch test262.")
    let failures = await withTaskGroup(of: (String, String?).self) { group in
      for file in files {
        group.addTask {
          let source = try? String(contentsOf: folder.appending(path: file), encoding: .utf8)
          return (file, GeneratedRegExpTest(source: source ?? "").run())
        }
      }
      var failures: [String: String] = [:]
      for await (file, failure) in group {
        if let failure { failures[file] = failure }
      }
      return failures
    }
    try ConformanceResult(
      name: "test262 generated RegExp",
      area: .javaScript,
      suite: "test262",
      path: "test/\(directory)",
      passing: files.count - failures.count,
      total: files.count,
      upstreamTotal: files.count,
      expectedFailures: ExpectedFailures.count(in: directory)
    ).write()
    try ExpectedFailures.check(failures, in: directory)
    print("test262 \(directory): \(files.count - failures.count) / \(files.count) passing")
  }
}
