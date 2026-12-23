import ConformanceRunner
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

  /// Every run of every test file in `directory`, skipped for `reason`: the
  /// runs its front matter asks for, read without running anything. A run is
  /// one test file in one mode, written `file.js mode`.
  static func skipped(_ directory: String, reason: SkipReason) -> [CaseResult] {
    var results: [CaseResult] = []
    for fileName in testFileNames(in: directory) {
      let url = testRoot.appending(path: directory).appending(path: fileName)
      let source = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
      for mode in Test262Metadata(source: source).modes {
        results.append(CaseResult(id: "\(fileName) \(mode.rawValue)", outcome: .skip(reason)))
      }
    }
    return results
  }

  /// Files with `_FIXTURE` in their name are modules that tests import.
  private static func isTestFile(_ path: String) -> Bool {
    path.hasSuffix(".js") && !path.contains("_FIXTURE")
  }

  /// Runs every test file in `directory` in each of its modes.
  static func score(_ directory: String) -> [CaseResult] {
    var results: [CaseResult] = []
    for fileName in testFileNames(in: directory) {
      let url = testRoot.appending(path: directory).appending(path: fileName)
      guard let source = try? String(contentsOf: url, encoding: .utf8) else {
        results.append(CaseResult(id: "\(fileName) unreadable", outcome: .error("unreadable")))
        continue
      }
      let metadata = Test262Metadata(source: source)
      let skipReason = skippedFiles["\(directory)/\(fileName)"]
      for mode in metadata.modes {
        if let skipReason {
          results.append(CaseResult(id: "\(fileName) \(mode.rawValue)", outcome: .skip(skipReason)))
          continue
        }
        let run = Test262Run(source: source, metadata: metadata, mode: mode, path: url.path)
        let outcome: Outcome =
          run.failure().map { .fail(expected: "passes", actual: $0) } ?? .pass
        results.append(CaseResult(id: "\(fileName) \(mode.rawValue)", outcome: outcome))
      }
    }
    return results
  }

  private struct Progress {
    var nextIndex = 0
    var results: [String: [CaseResult]] = [:]
  }

  /// Scores every directory on threads of their own with large stacks: the
  /// parser and compiler recurse, and so do calls from Swift into scripts.
  static func scoreDirectories(in folder: String) -> [String: [CaseResult]] {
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
