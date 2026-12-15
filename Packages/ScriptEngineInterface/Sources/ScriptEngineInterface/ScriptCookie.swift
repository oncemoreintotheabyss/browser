/// A `CookieListItem`: a cookie's name and value.
public struct ScriptCookie: Sendable, Hashable {
  public var name: String
  public var value: String

  public init(name: String, value: String) {
    self.name = name
    self.value = value
  }
}
