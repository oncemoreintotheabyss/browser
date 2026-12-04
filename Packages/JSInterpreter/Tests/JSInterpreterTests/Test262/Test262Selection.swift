import Foundation

/// Which part of test262 runs, and on how many threads. Both come from the
/// environment, so `script/test` can run one folder at a time on a laptop.
extension Test262 {
  /// The directories to run, from `JSINTERPRETER_TEST262`: comma-separated,
  /// relative to `test/`, such as `built-ins/Array,built-ins/JSON`. Each
  /// runs with everything below it. Unset or empty runs everything.
  static let selection: [String] =
    (ProcessInfo.processInfo.environment["JSINTERPRETER_TEST262"] ?? "")
    .split(separator: ",")
    .map { $0.trimmingCharacters(in: .whitespaces) }
    .filter { !$0.isEmpty }

  /// Whether to print why each failing run failed: `JSINTERPRETER_TEST262_VERBOSE`.
  static let isVerbose = ProcessInfo.processInfo.environment["JSINTERPRETER_TEST262_VERBOSE"] != nil

  /// Whether only some directories run, so the totals are partial.
  static var isPartial: Bool { !selection.isEmpty }

  /// Directories that only run when named in the selection: each loops
  /// over every code point through the matcher, which takes minutes in a
  /// debug build. JSRegExp runs the generated property escape tests itself,
  /// in a release build.
  static let slowDirectories = [
    "built-ins/RegExp/CharacterClassEscapes",
    "built-ins/RegExp/property-escapes",
  ]

  /// Whether `directory` is in the selection.
  static func isSelected(_ directory: String) -> Bool {
    let named = selection.filter { isPath(directory, below: $0) }
    guard let slow = slowDirectories.first(where: { isPath(directory, below: $0) }) else {
      return selection.isEmpty || !named.isEmpty
    }
    return named.contains { isPath($0, below: slow) }
  }

  /// Whether `path` is `prefix` or inside it.
  private static func isPath(_ path: String, below prefix: String) -> Bool {
    path == prefix || path.hasPrefix(prefix + "/")
  }

  /// How many threads score directories at once: `JSINTERPRETER_TEST262_THREADS`,
  /// else every core in CI and at most four elsewhere, so a laptop stays cool.
  static let threadCount: Int = {
    let environment = ProcessInfo.processInfo.environment
    let cores = ProcessInfo.processInfo.activeProcessorCount
    if let threads = environment["JSINTERPRETER_TEST262_THREADS"].flatMap(Int.init), threads > 0 {
      return threads
    }
    return environment["CI"] == nil ? min(4, cores) : cores
  }()
}
