import ConformanceRunner
import Foundation
import JSLexer
import JSParser
import Synchronization

/// The test262 suite as fetched by `script/bootstrap` into `Suites/test262`.
enum Test262 {
  static let packageRoot = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  static let testRoot = packageRoot.appending(path: "Suites/test262/test")

  /// The folders below `test/` that `script/bootstrap` asks for. The suite cache is shared with other
  /// packages, which may have fetched more; only these are run.
  static let folders = ["annexB/language", "language"]

  /// A directory's outcomes under both ratchets. A run is one test file parsed in one mode,
  /// written `file.js mode`.
  struct DirectoryResult: Sendable {
    /// Tests that must parse.
    var parse: [CaseResult] = []

    /// Negative syntax tests, which must be rejected.
    var reject: [CaseResult] = []
  }

  /// Every directory below `folders` that holds test files, relative to `testRoot`, sorted.
  static func directories() -> [String] {
    var directories: Set<String> = []
    for folder in folders {
      let subpaths =
        (try? FileManager.default.subpathsOfDirectory(atPath: testRoot.appending(path: folder).path))
        ?? []
      for subpath in subpaths where isTestFile(subpath) {
        let directory = URL(filePath: "\(folder)/\(subpath)").deletingLastPathComponent()
          .relativePath
        directories.insert(directory)
      }
    }
    return directories.sorted()
  }

  /// The names of the test files directly in `directory`, sorted.
  static func testFileNames(in directory: String) -> [String] {
    let names =
      (try? FileManager.default.contentsOfDirectory(
        atPath: testRoot.appending(path: directory).path)) ?? []
    return names.filter(isTestFile).sorted()
  }

  /// Files with `_FIXTURE` in their name are helpers that tests import, not tests.
  private static func isTestFile(_ path: String) -> Bool {
    path.hasSuffix(".js") && !path.contains("_FIXTURE")
  }

  /// The error from parsing `source` in `mode`, or nil if it parses. A tree that parses is also
  /// given to the scope analysis, which must not trap on anything the parser accepts.
  static func syntaxError(in source: String, mode: Test262Metadata.Mode) -> JSSyntaxError? {
    let text = mode == .strict ? "\"use strict\";\n" + source : source
    let parser = JSParser(source: text, sourceType: mode == .module ? .module : .script)
    do throws(JSSyntaxError) {
      let tree = try parser.parse()
      _ = JSScopeAnalysis(tree: tree)
      return nil
    } catch {
      return error
    }
  }

  /// Parses every test file in `directory` in each of its modes.
  static func score(_ directory: String) -> DirectoryResult {
    var result = DirectoryResult()
    for fileName in testFileNames(in: directory) {
      let url = testRoot.appending(path: directory).appending(path: fileName)
      guard let data = try? Data(contentsOf: url),
        let source = String(validating: data, as: UTF8.self)
      else {
        result.parse.append(
          CaseResult(id: "\(fileName) unreadable", outcome: .error("not readable as UTF-8")))
        continue
      }
      let metadata = Test262Metadata(source: source)
      for mode in metadata.modes {
        let run = "\(fileName) \(mode.rawValue)"
        let error = syntaxError(in: source, mode: mode)
        if metadata.isNegativeSyntax {
          let outcome: Outcome =
            error == nil ? .fail(expected: "a syntax error", actual: "parsed") : .pass
          result.reject.append(CaseResult(id: run, outcome: outcome))
        } else {
          let outcome: Outcome =
            error.map { .fail(expected: "parses", actual: "\($0)") } ?? .pass
          result.parse.append(CaseResult(id: run, outcome: outcome))
        }
      }
    }
    return result
  }

  /// The work the scoring threads share: which directory is next, and the results so far.
  private struct Progress {
    var nextIndex = 0
    var results: [String: DirectoryResult] = [:]
  }

  /// Scores every directory, in parallel, and returns the results by directory.
  ///
  /// The work runs on threads of its own, not on Swift's cooperative pool: the parser is recursive,
  /// and in a debug build the pool's small stacks hold only a couple of dozen levels of nesting.
  static func scoreDirectories() -> [String: DirectoryResult] {
    let directories = directories()
    let progress = Mutex(Progress())
    let group = DispatchGroup()
    for _ in 0..<ProcessInfo.processInfo.activeProcessorCount {
      group.enter()
      let thread = Thread {
        while let directory = nextDirectory(of: directories, progress: progress) {
          let result = score(directory)
          progress.withLock { $0.results[directory] = result }
        }
        group.leave()
      }
      thread.stackSize = 64 << 20
      thread.start()
    }
    group.wait()
    return progress.withLock { $0.results }
  }

  private static func nextDirectory(
    of directories: [String], progress: borrowing Mutex<Progress>
  ) -> String? {
    progress.withLock { progress in
      guard progress.nextIndex < directories.count else { return nil }
      progress.nextIndex += 1
      return directories[progress.nextIndex - 1]
    }
  }
}
