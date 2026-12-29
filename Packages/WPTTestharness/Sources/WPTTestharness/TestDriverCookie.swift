/// A cookie as a WebDriver command answers with it: the object `test_driver.get_all_cookies()`
/// and `test_driver.get_named_cookie()` give the page.
///
/// https://w3c.github.io/webdriver/#dfn-serialized-cookie
public struct TestDriverCookie: Encodable, Equatable, Sendable {
  public let name: String
  public let value: String
  public let path: String
  public let domain: String
  public let secure: Bool
  public let httpOnly: Bool

  /// When it expires, in whole seconds since the epoch; nil for a session cookie, which the
  /// serialized cookie leaves out.
  public let expiry: Int?

  /// `"None"`, `"Lax"`, or `"Strict"`.
  public let sameSite: String

  public init(
    name: String, value: String, path: String, domain: String, secure: Bool, httpOnly: Bool,
    expiry: Int?, sameSite: String
  ) {
    self.name = name
    self.value = value
    self.path = path
    self.domain = domain
    self.secure = secure
    self.httpOnly = httpOnly
    self.expiry = expiry
    self.sameSite = sameSite
  }
}
