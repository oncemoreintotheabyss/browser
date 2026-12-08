import ScriptEngineInterface
import os

/// Where page scripts' console output and uncaught exceptions go, for checks in the running
/// app: `log stream --predicate 'subsystem == "io.github.oncemoreintotheabyss.SwiftEngine"
/// && category == "Console"'`.
enum ConsoleLog {
  private static let logger = Logger(
    subsystem: "io.github.oncemoreintotheabyss.SwiftEngine", category: "Console")

  @MainActor
  static func write(_ message: ConsoleMessage) {
    switch message.level {
    case .debug: logger.debug("\(message.text, privacy: .public)")
    case .error: logger.error("\(message.text, privacy: .public)")
    case .info: logger.info("\(message.text, privacy: .public)")
    case .log: logger.notice("\(message.text, privacy: .public)")
    case .warn: logger.warning("\(message.text, privacy: .public)")
    }
  }

  /// An uncaught exception, as a browser's console shows one: "Uncaught", the message, and
  /// where it was thrown.
  @MainActor
  static func report(_ error: ScriptError) {
    let place = [error.url, error.line.map(String.init), error.column.map(String.init)]
      .compactMap(\.self)
      .joined(separator: ":")
    logger.error("Uncaught \(error.message, privacy: .public) at \(place, privacy: .public)")
  }
}
