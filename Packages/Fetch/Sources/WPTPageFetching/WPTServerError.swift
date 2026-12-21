/// Why wptserve cannot be reached as asked.
public struct WPTServerError: Error, CustomStringConvertible {
  public let description: String

  init(_ description: String) {
    self.description = description
  }
}
