import Foundation
import Synchronization

/// test262's `test/annexB`, `test/built-ins`, `test/intl402`,
/// `test/language`, and `test/staging`, as fetched by
/// `script/bootstrap` into `Suites/test262`.
enum Test262 {
  static let packageRoot = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  static let suiteRoot = packageRoot.appending(path: "Suites/test262")
  static let testRoot = suiteRoot.appending(path: "test")

  /// The folders below `test/` that run, each as a test of its own. The
  /// suite cache is shared with other packages, which may have fetched more.
  static let folders = [
    "annexB",
    "built-ins",
    "intl402",
    "language",
    "staging",
  ]

  /// A directory's score: how many runs it made and which of them failed. A
  /// run is one test file in one mode, written `file.js mode`.
  struct Tally: Sendable {
    var runCount = 0
    var failures: [String] = []
  }

  /// Every directory below `folder` that holds test files, relative to
  /// `testRoot`, sorted.
  static func directories(in folder: String) -> [String] {
    let root = testRoot.appending(path: folder).path
    let subpaths = (try? FileManager.default.subpathsOfDirectory(atPath: root)) ?? []
    var directories: Set<String> = []
    for subpath in subpaths where isTestFile(subpath) {
      directories.insert(
        URL(filePath: "\(folder)/\(subpath)").deletingLastPathComponent().relativePath)
    }
    return directories.sorted()
  }

  static func testFileNames(in directory: String) -> [String] {
    let path = testRoot.appending(path: directory).path
    let names = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
    return names.filter(isTestFile).sorted()
  }

  /// How many runs every test file in `folder` asks for, counted from the
  /// front matter without running anything: what the suite has upstream.
  static func upstreamRunCount(in folder: String) -> Int {
    var count = 0
    for directory in directories(in: folder) {
      for fileName in testFileNames(in: directory) {
        let url = testRoot.appending(path: directory).appending(path: fileName)
        let source = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        count += Test262Metadata(source: source).modes.count
      }
    }
    return count
  }

  /// Files with `_FIXTURE` in their name are modules that tests import.
  private static func isTestFile(_ path: String) -> Bool {
    path.hasSuffix(".js") && !path.contains("_FIXTURE")
  }

  /// Runs every test file in `directory` in each of its modes.
  static func score(_ directory: String) -> Tally {
    var tally = Tally()
    for fileName in testFileNames(in: directory) {
      let url = testRoot.appending(path: directory).appending(path: fileName)
      guard let source = try? String(contentsOf: url, encoding: .utf8) else {
        tally.runCount += 1
        tally.failures.append("\(fileName) unreadable")
        continue
      }
      let metadata = Test262Metadata(source: source)
      for mode in metadata.modes {
        tally.runCount += 1
        let run = Test262Run(source: source, metadata: metadata, mode: mode)
        guard let failure = run.failure() else { continue }
        tally.failures.append("\(fileName) \(mode.rawValue)")
        if isVerbose { print("\(directory)/\(fileName) \(mode.rawValue): \(failure)") }
      }
    }
    return tally
  }

  private struct Progress {
    var nextIndex = 0
    var results: [String: Tally] = [:]
  }

  /// Scores every directory on threads of their own with large stacks: the
  /// parser and compiler recurse, and so do calls from Swift into scripts.
  static func scoreDirectories(in folder: String) -> [String: Tally] {
    let directories = directories(in: folder).filter(isSelected)
    let progress = Mutex(Progress())
    let group = DispatchGroup()
    for _ in 0..<threadCount {
      group.enter()
      let thread = Thread {
        while let directory = nextDirectory(of: directories, progress: progress) {
          let result = score(directory)
          progress.withLock { $0.results[directory] = result }
        }
        group.leave()
      }
      thread.stackSize = 256 << 20
      thread.start()
    }
    group.wait()
    return progress.withLock { $0.results }
  }

  private static func nextDirectory(of directories: [String], progress: borrowing Mutex<Progress>)
    -> String?
  {
    progress.withLock { progress in
      guard progress.nextIndex < directories.count else { return nil }
      progress.nextIndex += 1
      return directories[progress.nextIndex - 1]
    }
  }
}
