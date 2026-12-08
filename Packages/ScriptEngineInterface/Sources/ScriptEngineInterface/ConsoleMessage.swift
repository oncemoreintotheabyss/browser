/// One message a script wrote with `console`.
///
/// https://console.spec.whatwg.org/#printer
public struct ConsoleMessage: Equatable, Sendable {
  /// Which method wrote it.
  public var level: ConsoleLevel

  /// The arguments, formatted and joined by spaces.
  public var text: String

  public init(level: ConsoleLevel, text: String) {
    self.level = level
    self.text = text
  }
}

/// The log level of a console message: the Console standard's `logLevel`.
public enum ConsoleLevel: String, Sendable {
  case debug
  case error
  case info
  case log
  case warn
}
