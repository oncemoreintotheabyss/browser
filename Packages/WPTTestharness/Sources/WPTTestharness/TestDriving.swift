/// What a test page's `test_driver` (upstream's `testdriver.js`) asks of the browser, as
/// WebDriver commands: the page's caller answers them, as a test runner drives a browser.
///
/// Each method calls `completion` once; the answer runs as a task of the page's run. Only the
/// page's own window is driven: a command for another browsing context rejects.
///
/// https://web-platform-tests.org/writing-tests/testdriver.html
@MainActor
public protocol TestDriving: AnyObject {
  /// Get All Cookies: every cookie that a request to `url` would carry, HttpOnly ones too.
  ///
  /// https://w3c.github.io/webdriver/#get-all-cookies
  func allCookies(for url: String, completion: @escaping @MainActor ([TestDriverCookie]) -> Void)

  /// Delete All Cookies: deletes every cookie that a request to `url` would carry.
  ///
  /// https://w3c.github.io/webdriver/#delete-all-cookies
  func deleteAllCookies(for url: String, completion: @escaping @MainActor () -> Void)
}
