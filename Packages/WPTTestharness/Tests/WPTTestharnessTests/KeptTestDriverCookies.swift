import WPTTestharness

/// The cookies a test page's `test_driver` sees in these tests: one secure, HttpOnly cookie
/// to begin with, whatever the URL, until the page deletes them all.
@MainActor
final class KeptTestDriverCookies: TestDriving {
  private var cookies = [
    TestDriverCookie(
      name: "kept", value: "1", path: "/", domain: "web-platform.test", secure: true,
      httpOnly: true, expiry: 1_893_456_000, sameSite: "Lax")
  ]

  /// The URLs the page asked about, in order.
  private(set) var urls: [String] = []

  func allCookies(for url: String, completion: @escaping @MainActor ([TestDriverCookie]) -> Void) {
    urls.append(url)
    completion(cookies)
  }

  func deleteAllCookies(for url: String, completion: @escaping @MainActor () -> Void) {
    urls.append(url)
    cookies = []
    completion()
  }
}
