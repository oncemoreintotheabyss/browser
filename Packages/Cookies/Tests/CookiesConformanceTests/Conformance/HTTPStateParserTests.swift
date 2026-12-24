import ConformanceRunner
import Cookies
import Foundation
import Testing
import WebURL

@testable import CookiesTestSupport

/// The http-state parser tests, `tests/data/parser/<id>-test` and `<id>-expected`, run as the
/// suite's server (`tools/testserver/testserver.py`) runs them: a top-level GET of
/// `http://home.example.org:8888/cookie-parser?<id>` answers with the test file's headers and a
/// redirect to its `Location`, or to `/cookie-parser-result?<id>`; the `Cookie` header of that
/// second request must equal the one `Cookie:` line of the expected file, or be absent when the
/// file has no such line (or more than one).
struct HTTPStateParserTests {
  private static let corpus = HTTPStateParserCorpus(
    folder: Suite.url("http-state/tests/data/parser"))

  private static let row = ReportRow(
    name: "http-state parser", area: .networking, suite: "http-state", path: "tests/data/parser",
    spec: "rfc6265bis")

  /// The date of the pinned commit, so that the corpus's fixed `Expires` dates (2019, 2027)
  /// stay in the future and its 2007 and 1980 ones in the past.
  private static let now = Date(timeIntervalSince1970: 1_502_290_942)

  /// Run against both stores: the cases exercise every table operation the algorithms use.
  @Test(arguments: StoreKind.allCases)
  func parser(kind: StoreKind) async throws {
    let ratchet = ConformanceRunner.Ratchet(row: Self.row, folders: Ratchet.folders)
    _ = try await ratchet.run(Self.corpus) { testCase in
      let directory = try TemporaryDirectory()
      let store = try kind.makeStore(clock: FixedClock(date: Self.now), directory: directory)
      let actual = try await run(testCase.input, in: store)
      let expected = expectedCookie(testCase.input.expected)
      let shown = [actual, expected].map { $0.map(Suite.escaped) ?? "(none)" }
      return ConformanceRunner.Outcome.comparing(expected: shown[1], actual: shown[0])
    }
  }

  /// The `Cookie` header of the second request, or nil when it has none.
  private func run(_ input: HTTPStateParserCorpus.Input, in store: any CookieStore) async throws
    -> String?
  {
    let url = WebURL("http://home.example.org:8888/cookie-parser?\(input.identifier)")!
    var location = "/cookie-parser-result?\(input.identifier)"
    for (name, value) in headers(input.test) {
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

  /// Each line's name and value, split as the server's `(\S+):\s*(.*)` does.
  private func headers(_ text: String) -> [(String, String)] {
    text.split(separator: "\n").compactMap { line in
      guard let colon = line.firstIndex(of: ":") else { return nil }

      let value = line[line.index(after: colon)...].drop(while: \.isPythonWhitespace)
      return (String(line[..<colon]), String(value))
    }
  }

  /// The server's `re.findall('Cookie:\s*(.*)', data)`, used only when there is one match.
  private func expectedCookie(_ text: String) -> String? {
    let matches = text.components(separatedBy: "Cookie:").dropFirst().map { rest in
      String(rest.drop(while: \.isPythonWhitespace).prefix { $0 != "\n" })
    }
    return matches.count == 1 ? matches[0] : nil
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
