/// An error SQLite reported: its result code and message.
public struct SQLiteError: Error, Equatable, Sendable, CustomStringConvertible {
  /// SQLite's (extended) result code.
  public let code: Int32

  /// SQLite's explanation, or what this package was doing when it failed.
  public let message: String

  public var description: String {
    "SQLite error \(code): \(message)"
  }
}
