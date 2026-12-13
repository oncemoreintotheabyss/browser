import ConformanceRunner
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

  @Test(arguments: directories)
  func directoryPasses(_ directory: String) async throws {
    let folder = ConformanceRows.testRoot.appending(path: directory)
    let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
      .filter { $0.hasSuffix(".js") }.sorted()
    #expect(!files.isEmpty, "Run script/bootstrap to fetch test262.")
    let results = await withTaskGroup(of: CaseResult.self) { group in
      for file in files {
        group.addTask {
          let source = try? String(contentsOf: folder.appending(path: file), encoding: .utf8)
          let failure = GeneratedRegExpTest(source: source ?? "").run()
          return CaseResult(
            id: file, outcome: failure.map { .fail(expected: "pass", actual: $0) } ?? .pass)
        }
      }
      var results: [CaseResult] = []
      for await result in group {
        results.append(result)
      }
      return results.sorted { $0.id < $1.id }
    }
    try ConformanceRows.checkGenerated(directory, results)
  }
}
