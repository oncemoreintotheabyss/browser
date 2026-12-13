import Foundation
import Testing
import WPTSubtests

/// web-platform-tests reference tests, rendered through every stage with
/// `PagePipeline` at 800 by 600 and compared pixel by pixel with the
/// pages they must match (or must not), under a ratchet per upstream
/// folder. A page with a script is not run, since scripts are not, and
/// counts only toward the folder's upstream total.
///
/// The tests expected to fail are listed, one path from the folder per line, in
/// `Tests/ExpectedFailures/wpt/<folder>.txt`. A test that fails without
/// being listed fails, and so does a listed test that passes. After
/// making more pass, run `RENDER_PAGE_TIGHTEN_RATCHET=1 script/test` to
/// drop them; `RENDER_PAGE_RECORD_RATCHET=1` writes the list of a newly
/// added folder; `RENDER_PAGE_WPT_LOG=<file>` appends each test's result
/// and time there as it ends. Never add a test to a list by hand.
struct ReftestConformanceTests {
  static let folders = [
    "css/CSS2/box-display",
    "css/css-flexbox",
  ]
  static let suiteRoot = ReferenceImage.packages.appending(path: "RenderPage/Suites/wpt")

  @Test(arguments: folders)
  func referenceTestsMatchExpectedFailures(folder: String) async throws {
    let directory = Self.suiteRoot.appending(path: folder)
    var tests: [String: Reftest] = [:]
    var notRun = 0
    // Pages that never finish rendering are not run, and count as failing;
    // each names its issue in the list.
    let hanging = Self.lines(
      of: ReferenceImage.packages.appending(
        path: "RenderPage/Tests/ExpectedFailures/wpt/\(folder).hangs.txt"))
    for file in try Self.reftests(in: folder) {
      let name = String(file.path.dropFirst(folder.count + 1))
      // Scripts are not run, so a page with one is not run either.
      guard try file.scripts().isEmpty else {
        notRun += 1
        continue
      }
      tests[name] = try? Reftest(file: directory.appending(path: name))
    }
    let total = tests.count
    let failures = await Self.failures(of: tests.filter { !hanging.contains($0.key) })
      .union(hanging.intersection(tests.keys))
    #expect(total > 0, "no reference tests in \(folder); run script/bootstrap")
    let listFile = ReferenceImage.packages.appending(
      path: "RenderPage/Tests/ExpectedFailures/wpt/\(folder).txt")
    let environment = ProcessInfo.processInfo.environment
    if environment["RENDER_PAGE_RECORD_RATCHET"] != nil { try Self.write(failures, to: listFile) }
    let listed = Self.lines(of: listFile)
    try ConformanceResult(
      name: "wpt css reftests", area: .css, suite: "wpt", path: folder,
      passing: total - failures.count, total: total, upstreamTotal: total + notRun,
      expectedFailures: listed.count
    ).write()
    #expect(failures.subtracting(listed).sorted() == [], "\(folder): failed without being listed")
    let unexpectedPasses = listed.subtracting(failures)
    if environment["RENDER_PAGE_TIGHTEN_RATCHET"] != nil, !unexpectedPasses.isEmpty {
      try Self.write(listed.intersection(failures), to: listFile)
    } else {
      #expect(unexpectedPasses.sorted() == [], "\(folder): listed as failing, and pass")
    }
  }

  /// The reftests in a folder and the folders inside it, by their paths
  /// from the folder, found as WPT's manifest finds them: the same pages
  /// Layout's not-run-yet count sees as reftests.
  static func reftests(in folder: String) throws -> [WPTTestFile] {
    try WPTTestDirectory(path: folder, suiteFolder: suiteRoot).testFiles()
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

  /// The first word of each line of a list, which may follow with a
  /// comment (an issue number); empty when there is no list.
  private static func lines(of file: URL) -> Set<String> {
    let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
    return Set(
      text.split(separator: "\n").compactMap { $0.split(separator: " ").first.map(String.init) })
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

  private static func write(_ failures: Set<String>, to file: URL) throws {
    try FileManager.default.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try failures.sorted().map { $0 + "\n" }.joined().write(
      to: file, atomically: true, encoding: .utf8)
  }
}
