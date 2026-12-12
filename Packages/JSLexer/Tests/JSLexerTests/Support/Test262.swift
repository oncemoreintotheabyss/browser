import Foundation
import JSLexer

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

  /// What the lexer made of one test file.
  struct Outcome: Sendable {
    var metadata: Test262Metadata
    var error: JSLexicalError?
  }

  /// One directory's score under a ratchet: how many tests it ran and which of them failed.
  struct DirectoryResult: Sendable {
    var testCount = 0
    var failures: [String] = []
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

  /// How many test files below `folders` a ratchet counts, given each file's directory and front
  /// matter, read without tokenizing anything: what the suite has upstream. The lexer tokenizes a
  /// file once whatever modes it runs in, so a file is one test.
  static func upstreamTestCount(where isCounted: (String, Test262Metadata) -> Bool) -> Int {
    var count = 0
    for directory in directories() {
      for fileName in testFileNames(in: directory) {
        let url = testRoot.appending(path: directory).appending(path: fileName)
        let source = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        if isCounted(directory, Test262Metadata(source: source)) { count += 1 }
      }
    }
    return count
  }

  /// Files with `_FIXTURE` in their name are helpers that tests import, not tests.
  private static func isTestFile(_ path: String) -> Bool {
    path.hasSuffix(".js") && !path.contains("_FIXTURE")
  }

  /// Tokenizes one test file as a Script or a Module, as its metadata says.
  static func tokenize(_ fileName: String, in directory: String) -> Outcome? {
    let url = testRoot.appending(path: directory).appending(path: fileName)
    guard let data = try? Data(contentsOf: url),
      let source = String(validating: data, as: UTF8.self)
    else {
      return nil
    }
    let metadata = Test262Metadata(source: source)
    var tokenizer = ContextTrackingTokenizer(
      source: source, sourceType: metadata.isModule ? .module : .script)
    do throws(JSLexicalError) {
      while try tokenizer.nextToken().kind != .endOfFile {}
      return Outcome(metadata: metadata, error: nil)
    } catch {
      return Outcome(metadata: metadata, error: error)
    }
  }

  /// Runs `score` for every directory, in parallel, and returns the results by directory.
  static func scoreDirectories(
    _ score: @escaping @Sendable (String) -> DirectoryResult
  ) async -> [String: DirectoryResult] {
    await withTaskGroup(of: (String, DirectoryResult).self) { group in
      for directory in directories() {
        group.addTask { (directory, score(directory)) }
      }
      var results: [String: DirectoryResult] = [:]
      for await (directory, result) in group {
        results[directory] = result
      }
      return results
    }
  }
}
