import Foundation
import Testing

@testable import Fetch
@testable import FetchTestSupport

/// `fetch/h1-parsing` at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78. Each test has a
/// server write a response by hand and close the connection: an `.asis` file served as it is,
/// or what `resources/message.py` and `resources/status-code.py` write. The bytes go through
/// the HTTP/1.1 parser the real network uses; a parse failure is `fetch()` rejecting.
/// The subtests that load frames, scripts, or images need a page and are not run.
@Suite struct WPTH1ParsingTests {
  static let characters = ["LF", "CR", "HTAB", "SP", "NUL", "COLON"]
  static let positions = [
    "first", "in-http", "before-slash", "after-slash", "before-dot", "after-dot", "after-ver",
    "before-num", "after-num", "before-reason", "after-reason", "leading", "in-name",
    "before-colon", "after-colon", "in-value", "after-value",
  ]
  /// The positions where `h1-parsing.tentative.html` expects HTAB or SP to fetch without an
  /// error; everything else it expects to be a network error.
  static let validWhitespacePositions: Set = [
    "before-reason", "after-reason", "after-colon", "in-value", "after-value",
  ]

  /// The fetch half of `h1-parsing.tentative.html`: one of six characters inserted at each of
  /// seventeen positions of a response. An erratum's `corrected` is what the test's own table
  /// says of a response that should fetch: "Valid".
  @Test func characterAtEachPosition() throws {
    let ratchet = Ratchet(upstreamPath: "wpt/fetch/h1-parsing/h1-parsing.tentative.html")
    var errata = try ratchet.errata()
    let errataCount = errata.count
    var outcomes: [(name: String, passed: Bool)] = []
    for character in Self.characters {
      for position in Self.positions {
        let isValid =
          ["HTAB", "SP"].contains(character) && Self.validWhitespacePositions.contains(position)
        let feed = HTTP1Feed.parse(
          try Self.resource("parsing_\(character)_\(position).asis"))
        let name =
          isValid
          ? "\(character) at <\(position)> should fetch without an error"
          : "\(character) at <\(position)> should result in Network Error (fetch)"
        var passed = isValid ? Self.isOK(feed) : feed.failure != nil
        if let erratum = errata.removeValue(forKey: name) {
          #expect(!passed, "\(name) passes: delete its erratum")
          #expect(try erratum.corrected(as: String.self) == "Valid")
          passed = Self.isOK(feed)
        }
        outcomes.append((name, passed))
      }
    }
    #expect(errata.isEmpty, "Errata that name no case: \(errata.keys.sorted())")
    try ratchet.check(cases: Ratchet.numbered(outcomes), errata: errataCount)
  }

  /// `lone-cr.window.js`: a CR not followed by LF before the body is a network error.
  @Test func loneCarriageReturn() throws {
    let inputs = [
      "HTTP/1.1\r200 OK\n\nBODY",
      "HTTP/1.1 200\rOK\n\nBODY",
      "HTTP/1.1 200 OK\n\rHeader: Value\n\nBODY",
      "HTTP/1.1 200 OK\nHeader\r: Value\n\nBODY",
      "HTTP/1.1 200 OK\nHeader:\r Value\n\nBODY",
      "HTTP/1.1 200 OK\nHeader: Value\r\n\nBody",
      "HTTP/1.1 200 OK\nHeader: Value\r\r\nBODY",
      "HTTP/1.1 200 OK\nHeader: Value\rHeader2: Value2\n\nBODY",
      "HTTP/1.1 200 OK\nHeader: Value\n\rBODY",
      "HTTP/1.1 200 OK\nHeader: Value\n\r",
    ]
    let outcomes = inputs.map { input in
      let feed = HTTP1Feed.parse(Array(input.utf8))
      let name = "Parsing response with a lone CR before message-body (\(input))"
      return (name: Ratchet.escaped(name), passed: feed.failure != nil)
    }
    try Ratchet(upstreamPath: "wpt/fetch/h1-parsing/lone-cr.window.js").check(outcomes)
  }

  /// `status-code.window.js`: what `status-code.py` writes, `HTTP/1.1 ` and the input, one
  /// bare-LF field line, and the connection closing.
  @Test func statusCode() throws {
    let outcomes = Self.statusCodeCases.map { input, expected in
      let feed = HTTP1Feed.parse(Array("HTTP/1.1 \(input)\nheader-parsing: is sad\n".utf8))
      let name = "HTTP/1.1 \(input) \(expected == nil ? "(network error)" : "")"
      guard let expected else { return (name: name, passed: feed.failure != nil) }
      let passed =
        feed.failure == nil && feed.status == expected.status
        && feed.statusMessage == expected.text && feed.headers == ["header-parsing: is sad"]
      return (name: name, passed: passed)
    }
    try Ratchet(upstreamPath: "wpt/fetch/h1-parsing/status-code.window.js").check(outcomes)
  }

  static let statusCodeCases: [(input: String, expected: (status: Int, text: String)?)] = [
    ("", nil),
    ("BLAH", nil),
    ("0 OK", (0, "OK")),
    ("1 OK", (1, "OK")),
    ("99 NOT OK", (99, "NOT OK")),
    ("077 77", (77, "77")),
    ("099 HELLO", (99, "HELLO")),
    ("200", (200, "")),
    ("999 DOES IT MATTER", (999, "DOES IT MATTER")),
    ("1000 BOO", nil),
    ("0200 BOO", nil),
    ("65736 NOT 200 OR SOME SUCH", nil),
    ("131072 HI", nil),
    ("-200 TEST", nil),
    ("0xA", nil),
    ("C8", nil),
  ]

  /// The one fetch subtest of `resources-with-0x00-in-header.window.js`; the other three load
  /// a script, a frame, and an image.
  @Test func nulInAHeader() throws {
    let feed = HTTP1Feed.parse(try Self.resource("blue-with-0x00-in-a-header.asis"))
    try Ratchet(upstreamPath: "wpt/fetch/h1-parsing/resources-with-0x00-in-header.window.js")
      .check([("Expect network error for fetch with 0x00 in a header", feed.failure != nil)])
  }

  static func resource(_ name: String) throws -> [UInt8] {
    Array(try Fixtures.wptData("fetch/h1-parsing/resources/\(name)"))
  }

  /// `response.ok`: the fetch succeeded with a status from 200 to 299.
  static func isOK(_ feed: HTTP1Feed) -> Bool {
    feed.failure == nil && (200...299).contains(feed.status ?? 0)
  }
}
