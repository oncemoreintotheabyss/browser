import ConformanceRunner
import Foundation
import Testing
import WPTSubtests

/// web-platform-tests reference tests, rendered through every stage with
/// `PagePipeline` at 800 by 600 and compared pixel by pixel with the
/// pages they must match (or must not), under a ConformanceRunner ratchet
/// per upstream folder. A page with a script is skipped, since scripts
/// are not run.
///
/// The tests expected to fail are listed, one path from the folder per line, in
/// `Tests/ExpectedFailures/wpt/<folder>.txt`. A test that fails without
/// being listed fails, and so does a listed test that passes. After
/// making more pass, run `CONFORMANCE_RATCHET=tighten script/test` to
/// drop them; `CONFORMANCE_RATCHET=record` writes the list of a newly
/// added folder; `RENDER_PAGE_WPT_LOG=<file>` appends each test's result
/// and time there as it ends. Never add a test to a list by hand.
struct ReftestConformanceTests {
  static let folders = [
    "css/CSS2/box-display",
    "css/css-flexbox",
  ]
  /// The browser-specs shortname of the spec each folder measures.
  static let specs = [
    "css/CSS2/box-display": "CSS2",
    "css/css-flexbox": "css-flexbox-1",
  ]
  /// The report row each folder adds up in: one per spec, shared with the other packages that
  /// report the spec's directory, so the site shows each spec once.
  static let rowNames = [
    "css/CSS2/box-display": "wpt CSS2",
    "css/css-flexbox": "wpt css-flexbox",
  ]
  static let suiteRoot = ReferenceImage.packages.appending(path: "RenderPage/Suites/wpt")

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that what
  /// other packages fetched into the shared cache does not change what is found.
  static let fetchedFolders = [
    "common",
    "css/CSS2",
    "css/compositing",
    "css/css-backgrounds",
    "css/css-borders",
    "css/css-flexbox",
    "css/css-image-animation",
    "css/css-images",
    "css/css-masking",
    "css/css-painting",
    "css/css-shadow",
    "css/css-text-decor",
    "css/css-ui",
    "css/css-will-change",
    "css/fill-stroke",
    "css/filter-effects",
    "css/reference",
    "css/support",
    "resources",
  ]

  @Test(arguments: folders)
  func referenceTestsMatchExpectedFailures(folder: String) async throws {
    let directory = Self.suiteRoot.appending(path: folder)
    var tests: [String: Reftest] = [:]
    var outcomes: [CaseResult] = []
    // Pages that never finish rendering are not run, and count as failing;
    // each names its issue in the list.
    let hanging = Self.hanging(in: folder)
    for file in try Self.reftests(in: folder) {
      let name = String(file.path.dropFirst(folder.count + 1))
      // Scripts are not run, so a page with one is not run either.
      guard try file.scripts().isEmpty else {
        outcomes.append(CaseResult(id: name, outcome: .skip(.needsScripting)))
        continue
      }
      tests[name] = try? Reftest(file: directory.appending(path: name))
    }
    #expect(!tests.isEmpty, "no reference tests in \(folder); run script/bootstrap")
    // A reference outside the fetched folders is missing, wherever the shared cache has it.
    let unfetched = Set(tests.filter { Self.hasUnfetchedReference($0.value) }.keys)
    let failures = await Self.failures(
      of: tests.filter { hanging[$0.key] == nil && !unfetched.contains($0.key) })
    for name in tests.keys {
      let outcome: Outcome =
        if let issue = hanging[name] {
          .error("never finishes rendering, \(issue)")
        } else if unfetched.contains(name) {
          .fail(expected: "matches its references", actual: "a reference is in no folder fetched")
        } else if failures.contains(name) {
          .fail(expected: "matches its references", actual: "does not")
        } else {
          .pass
        }
      outcomes.append(CaseResult(id: name, outcome: outcome))
    }
    let row = ReportRow(
      name: Self.rowNames[folder] ?? "wpt css reftests", area: .css, suite: "wpt", path: folder,
      spec: Self.specs[folder])
    try Ratchet(row: row).check(outcomes)
  }

  /// Whether a reference of `test` is in no folder `script/bootstrap` fetches (#2934).
  private static func hasUnfetchedReference(_ test: Reftest) -> Bool {
    !test.references(outside: fetchedFolders, of: suiteRoot).isEmpty
  }

  /// The pages of `folder` that never finish rendering, each with the
  /// issue its line in `<folder>.hangs.txt` names after it.
  private static func hanging(in folder: String) -> [String: String] {
    let file = ReferenceImage.packages.appending(
      path: "RenderPage/Tests/ExpectedFailures/wpt/\(folder).hangs.txt")
    let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
    var hanging: [String: String] = [:]
    for line in text.split(separator: "\n") {
      let words = line.split(separator: " ", maxSplits: 1)
      guard let name = words.first else { continue }
      hanging[String(name)] = words.count > 1 ? String(words[1]) : "no issue named"
    }
    return hanging
  }

  /// The reftests in a folder and the folders inside it, by their paths
  /// from the folder, found as WPT's manifest finds them: the same pages
  /// Layout's not-run-yet count sees as reftests.
  static func reftests(in folder: String) throws -> [WPTTestFile] {
    try WPTTestDirectory(path: folder, suiteFolder: suiteRoot, fetchedFolders: fetchedFolders)
      .testFiles()
      .filter { try $0.kind() == .reftest }
  }

  /// How many renderers run at once: a folder of a thousand pages takes
  /// minutes one page at a time.
  static let shardCount = 4

  /// The names of the tests that fail, rendered in `shardCount` shards at
  /// once, each with a renderer of its own.
  private static func failures(of tests: [String: Reftest]) async -> Set<String> {
    let names = tests.keys.sorted()
    return await withTaskGroup(of: Set<String>.self) { group in
      for shard in 0..<shardCount {
        let shardTests = stride(from: shard, to: names.count, by: shardCount)
          .map { index in names[index] }
          .compactMap { name in tests[name].map { (name, $0) } }
        group.addTask { await failures(ofShard: shardTests) }
      }
      return await group.reduce(into: []) { $0.formUnion($1) }
    }
  }

  private static func failures(ofShard tests: [(String, Reftest)]) async -> Set<String> {
    var renderer = ReftestRenderer()
    var failures: Set<String> = []
    for (name, test) in tests {
      let start = ContinuousClock.now
      let passes = await renderer.passes(test)
      if !passes { failures.insert(name) }
      log("\(name) \(passes ? "passes" : "fails") in \(ContinuousClock.now - start)\n")
    }
    return failures
  }

  /// Appends a line to the file `RENDER_PAGE_WPT_LOG` names, if it names
  /// one: a file of its own, written as each page ends, since the test's
  /// output is buffered and may not reach the terminal before a timeout.
  private static func log(_ line: String) {
    guard let log = ProcessInfo.processInfo.environment["RENDER_PAGE_WPT_LOG"] else { return }
    append(line, to: URL(filePath: log))
  }

  private static func append(_ line: String, to file: URL) {
    if !FileManager.default.fileExists(atPath: file.path()) {
      FileManager.default.createFile(atPath: file.path(), contents: nil)
    }
    guard let handle = try? FileHandle(forWritingTo: file) else { return }
    defer { try? handle.close() }
    _ = try? handle.seekToEnd()
    try? handle.write(contentsOf: Data(line.utf8))
  }
}
