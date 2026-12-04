import Cookies
import Foundation
import Testing
import WebURL

/// The http-state parser tests, `tests/data/parser/<id>-test` and `<id>-expected`, run as the
/// suite's server (`tools/testserver/testserver.py`) runs them: a top-level GET of
/// `http://home.example.org:8888/cookie-parser?<id>` answers with the test file's headers and a
/// redirect to its `Location`, or to `/cookie-parser-result?<id>`; the `Cookie` header of that
/// second request must equal the one `Cookie:` line of the expected file, or be absent when the
/// file has no such line (or more than one).
struct HTTPStateParserTests {
  private static let folder = Suite.url("http-state/tests/data/parser")

  /// The date of the pinned commit, so that the corpus's fixed `Expires` dates (2019, 2027)
  /// stay in the future and its 2007 and 1980 ones in the past.
  private static let now = Date(timeIntervalSince1970: 1_502_290_942)

  /// Run against both stores: the cases exercise every table operation the algorithms use.
  @Test(arguments: StoreKind.allCases)
  func parser(kind: StoreKind) async throws {
    let names = try FileManager.default.contentsOfDirectory(
      atPath: Self.folder.path(percentEncoded: false))
    let identifiers = names.filter { $0.hasSuffix("-test") }.map { String($0.dropLast(5)) }.sorted()
    var outcomes: [Outcome] = []
    for identifier in identifiers {
      let directory = try TemporaryDirectory()
      let store = try kind.makeStore(clock: FixedClock(date: Self.now), directory: directory)
      let actual = try await run(identifier, in: store)
      let expected = try expectedCookie(identifier)
      outcomes.append(Outcome(name: identifier, passed: actual == expected))
      if actual != expected {
        let shown = [actual, expected].map { $0.map(Suite.escaped) ?? "(none)" }
        print("http-state \(identifier): sent \(shown[0]), expected \(shown[1])")
      }
    }

    try Ratchet(name: "http-state parser", suite: "http-state", path: "tests/data/parser").check(
      outcomes)
  }

  /// The `Cookie` header of the second request, or nil when it has none.
  private func run(_ identifier: String, in store: any CookieStore) async throws -> String? {
    let url = WebURL("http://home.example.org:8888/cookie-parser?\(identifier)")!
    var location = "/cookie-parser-result?\(identifier)"
    for (name, value) in try headers(identifier) {
      if name.lowercased() == "set-cookie" {
        try await store.receive(setCookie: value, for: navigation(to: url))
      } else if name.lowercased() == "location" {
        location = value
      }
    }
    guard let resultURL = WebURL(location, base: url) else { return nil }

    let cookies = try await store.cookieString(for: navigation(to: resultURL))
    return cookies.isEmpty ? nil : cookies
  }

  private func navigation(to url: WebURL) -> CookieRequest {
    CookieRequest(url: url, sameSiteStatus: .sameSite, isTopLevelNavigation: true)
  }

  /// Each line's name and value, split as the server's `(\S+):\s*(.*)` does. Bytes are kept
  /// as code points (isomorphic), so the corpus's UTF-8 reaches the store as the server sent it.
  private func headers(_ identifier: String) throws -> [(String, String)] {
    let text = try isomorphicText(Self.folder.appending(path: "\(identifier)-test"))
    return text.split(separator: "\n").compactMap { line in
      guard let colon = line.firstIndex(of: ":") else { return nil }

      let value = line[line.index(after: colon)...].drop(while: \.isPythonWhitespace)
      return (String(line[..<colon]), String(value))
    }
  }

  /// The server's `re.findall('Cookie:\s*(.*)', data)`, used only when there is one match.
  private func expectedCookie(_ identifier: String) throws -> String? {
    let text = try isomorphicText(Self.folder.appending(path: "\(identifier)-expected"))
    let matches = text.components(separatedBy: "Cookie:").dropFirst().map { rest in
      String(rest.drop(while: \.isPythonWhitespace).prefix { $0 != "\n" })
    }
    return matches.count == 1 ? matches[0] : nil
  }

  private func isomorphicText(_ url: URL) throws -> String {
    let bytes = try Data(contentsOf: url)
    return String(String.UnicodeScalarView(bytes.map { Unicode.Scalar($0) }))
  }
}

/// A clock that never moves.
private struct FixedClock: CookieClock {
  var date: Date

  func now() -> Date {
    date
  }
}

extension Character {
  /// Python 2's `\s` in a byte string: space, tab, newline, return, form feed, vertical tab.
  fileprivate var isPythonWhitespace: Bool {
    [" ", "\t", "\n", "\r", "\u{0C}", "\u{0B}"].contains(self)
  }
}
