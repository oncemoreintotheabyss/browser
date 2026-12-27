import ConformanceRunner
import Foundation
import JSInterpreter
import Synchronization

/// Asks a fresh runtime which built-ins it has, by running `Tests/Fixtures/BuiltinsCoverage/
/// implemented.js` over their paths.
struct ImplementedBuiltins {
  struct Failure: Error, CustomStringConvertible {
    var description: String
  }

  var script = PackageFolders(containing: #filePath).fixtures.appending(
    path: "BuiltinsCoverage/implemented.js")

  /// The IDs of the paths the realm has.
  func ids(of paths: [BuiltinPath]) throws -> Set<String> {
    let request = paths.map { path in
      [
        "accessor": path.accessor?.rawValue ?? "", "id": path.id, "keys": path.keys,
        "root": path.root,
      ] as [String: any Sendable]
    }
    let json = try JSONSerialization.data(withJSONObject: request, options: [.sortedKeys])
    let source =
      try String(contentsOf: script, encoding: .utf8)
      + "\nJSON.stringify(implementedBuiltins(\(String(decoding: json, as: UTF8.self))));\n"
    let text = try Self.evaluateOnALargeStack(source)
    return Set(try JSONDecoder().decode([String].self, from: Data(text.utf8)))
  }

  /// The script's completion value as a string, run on a thread with room for the parser,
  /// which a test's thread does not have.
  private static func evaluateOnALargeStack(_ source: String) throws -> String {
    let result = Mutex<Result<String, Failure>>(.failure(Failure(description: "did not run")))
    let done = DispatchSemaphore(value: 0)
    let thread = Thread {
      var runtime = JSRuntime()
      do {
        let value = try runtime.evaluateScript(source)
        let text = try runtime.string(of: value)
        result.withLock { $0 = .success(text) }
      } catch {
        result.withLock { $0 = .failure(Failure(description: "implemented.js: \(error)")) }
      }
      done.signal()
    }
    thread.stackSize = 64 << 20
    thread.start()
    done.wait()
    return try result.withLock { try $0.get() }
  }
}
