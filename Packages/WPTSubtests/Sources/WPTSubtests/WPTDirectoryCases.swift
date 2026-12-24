import ConformanceRunner
import Foundation
import Synchronization

/// ConformanceRunner's adapter for a whole web-platform-tests directory: the cases of every test
/// file in it (each file's `WPTSubtestCases`), less the files the package runs elsewhere, so that
/// one ratchet reports what is not run yet as one record.
///
/// A case's ID is its file's path from the directory, followed by ` | ` and the subtest's ID
/// when the file has named subtests; its input is the file's path from the root of the
/// checkout; its standing is the one web-platform-tests gives the file by its path.
public struct WPTDirectoryCases: SuiteAdapter, Sendable {
  public var directory: WPTTestDirectory

  /// The paths, from the root of the checkout, of the files left out.
  public var excluded: Set<String>

  public init(directory: WPTTestDirectory, excluding excluded: Set<String> = []) {
    self.directory = directory
    self.excluded = excluded
  }

  public func cases() throws -> [TestCase<String>] {
    let files = try directory.testFiles().filter { !excluded.contains($0.path) }
    let subtests = try Self.subtestIDs(of: files)
    return zip(files, subtests).flatMap { file, ids in
      let path = String(file.path.dropFirst(directory.path.count + 1))
      let standing = CaseStanding(webPlatformTestPath: file.path)
      return ids.map { id in
        let caseID = id == file.path ? path : "\(path) | \(id)"
        return TestCase(id: caseID, input: file.path, standing: standing)
      }
    }
  }

  /// Each file's case IDs, in the files' order, counted at once: counting runs each
  /// testharness.js file in JavaScriptCore, and a directory can hold thousands.
  private static func subtestIDs(of files: [WPTTestFile]) throws -> [[String]] {
    let counted = Mutex<[Int: Result<[String], CountFailure>]>([:])
    DispatchQueue.concurrentPerform(iterations: files.count) { index in
      let result: Result<[String], CountFailure>
      do {
        result = .success(try WPTSubtestCases(file: files[index]).cases().map(\.id))
      } catch {
        result = .failure(CountFailure(path: files[index].path, reason: "\(error)"))
      }
      counted.withLock { $0[index] = result }
    }
    let results = counted.withLock { $0 }
    return try files.indices.map { index in try results[index]?.get() ?? [] }
  }

  /// A file that could not be counted.
  struct CountFailure: Error, CustomStringConvertible {
    var path: String
    var reason: String

    var description: String { "\(path): \(reason)" }
  }
}
