/// An exception a script threw and did not catch, as plain data.
public struct ScriptError: Error, Equatable, Sendable {
  /// The exception converted to a string, such as `"TypeError: x is not a function"`.
  public var message: String

  /// The URL of the script it was thrown in, when the engine knows it.
  public var url: String?

  /// The 1-based line it was thrown at, counted in the document for an inline script.
  public var line: Int?

  /// The 1-based column it was thrown at.
  public var column: Int?

  public init(message: String, url: String? = nil, line: Int? = nil, column: Int? = nil) {
    self.message = message
    self.url = url
    self.line = line
    self.column = column
  }
}
