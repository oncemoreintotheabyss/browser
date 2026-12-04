/// An error SQLite reported: its result code and message.
///
/// Internal, unlike `Cookies.SQLiteError`, so that a module importing both packages has one
/// type of that name; callers see it as `any Error`.
struct SQLiteError: Error, Equatable, Sendable, CustomStringConvertible {
  /// SQLite's (extended) result code.
  let code: Int32

  /// SQLite's explanation, or what this package was doing when it failed.
  let message: String

  var description: String {
    "SQLite error \(code): \(message)"
  }
}
