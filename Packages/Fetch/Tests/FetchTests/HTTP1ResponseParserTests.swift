import Testing

@testable import Fetch
@testable import FetchTestSupport

/// RFC 9112's message parsing and framing, over recorded byte streams split at every boundary.
@Suite struct HTTP1ResponseParserTests {
  static func text(_ feed: HTTP1Feed) -> String { String(decoding: feed.body, as: UTF8.self) }

  @Test func contentLengthFramesTheBody() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("content-length")
    #expect(feed.status == 200)
    #expect(feed.statusMessage == "OK")
    #expect(Self.text(feed) == "hello")
    #expect(feed.isPersistent)
    #expect(feed.failure == nil)
  }

  /// The Fetch standard's "extract a length": a value that is not digits is no length.
  @Test func contentLengthThatIsNotDigitsIsIgnored() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("content-length-signed")
    #expect(feed.failure == nil)
    #expect(Self.text(feed) == "hello")
    #expect(!feed.isPersistent)
  }

  @Test func identicalContentLengthsAreOne() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("content-length-list")
    #expect(Self.text(feed) == "hello")
  }

  @Test(arguments: [
    "bad-status-code", "chunk-size-not-hexadecimal", "chunk-without-line-end",
    "content-length-conflict", "http09", "http10-transfer-encoding",
    "http2-version", "switching-protocols", "transfer-coding-unsupported",
  ])
  func malformedResponsesFail(name: String) throws {
    let feed = try HTTP1Feed.parseSplitEverywhere(name)
    #expect(feed.failure == .malformed)
  }

  @Test(arguments: ["empty", "truncated-chunked", "truncated-content-length", "truncated-head"])
  func responsesCutShortFail(name: String) throws {
    let feed = try HTTP1Feed.parseSplitEverywhere(name)
    #expect(feed.failure == .closedEarly)
  }

  @Test func chunkedBodiesIgnoreExtensionsAndTrailers() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("chunked")
    #expect(Self.text(feed) == "hello, world!!!")
    #expect(feed.isPersistent)
    #expect(!feed.headers.contains { $0.hasPrefix("Trailer-Field") })
  }

  @Test func transferEncodingOverridesContentLengthAndClosesTheConnection() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("chunked-over-content-length")
    #expect(Self.text(feed) == "ok")
    #expect(!feed.isPersistent)
  }

  @Test func aBodyWithoutFramingEndsWithTheConnection() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("close-delimited")
    #expect(Self.text(feed) == "until the end")
    #expect(!feed.isPersistent)
    let old = try HTTP1Feed.parseSplitEverywhere("http10")
    #expect(Self.text(old) == "old")
  }

  @Test func persistenceFollowsVersionAndConnection() throws {
    #expect(try !HTTP1Feed.parseSplitEverywhere("connection-close").isPersistent)
    #expect(try HTTP1Feed.parseSplitEverywhere("http10-keep-alive").isPersistent)
  }

  @Test func interimResponsesAreSkipped() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("interim")
    #expect(feed.status == 200)
    #expect(!feed.headers.contains { $0.hasPrefix("Link") })
    #expect(Self.text(feed) == "ok")
  }

  @Test func obsoleteLineFoldingBecomesSpaces() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("folded")
    #expect(feed.headers.first == "X-Folded: a b c")
  }

  @Test func bareLineFeedsEndLines() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("bare-lf")
    #expect(feed.headers == ["Content-Type: text/plain", "Content-Length: 2"])
    #expect(Self.text(feed) == "ok")
  }

  /// As browsers read WPT `cors/resources/cors-headers.asis`.
  @Test func aFieldLineInACRLFHeadMayEndInABareLineFeed() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("bare-lf-field-in-crlf-head")
    #expect(feed.headers == ["A: 1", "B: 2", "Content-Length: 2"])
    #expect(Self.text(feed) == "ok")
  }

  @Test func emptyLinesBeforeTheStatusLineAreSkipped() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("leading-empty-lines")
    #expect(feed.status == 204)
    #expect(feed.isPersistent)
  }

  @Test func theReasonPhraseIsOptional() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("no-reason-phrase")
    #expect(feed.status == 200)
    #expect(feed.statusMessage == "")
  }

  /// As browsers read one, and a proxy must (RFC 9112 section 5.1).
  @Test func whitespaceBeforeAFieldsColonIsDropped() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("space-before-colon")
    #expect(feed.headers == ["X-Tab: a", "Content-Length: 5"])
    #expect(Self.text(feed) == "hello")
    #expect(feed.isPersistent)
  }

  @Test func aFieldWithWhitespaceBeforeItsColonFramesTheBodyAsAnyOther() throws {
    let conflict = try HTTP1Feed.parseSplitEverywhere("space-before-colon-content-length-conflict")
    #expect(conflict.failure == .malformed)
    let chunked = try HTTP1Feed.parseSplitEverywhere("space-before-colon-chunked")
    #expect(Self.text(chunked) == "ok")
    #expect(!chunked.isPersistent)
  }

  @Test(arguments: ["field-name-not-a-token", "field-without-a-name"])
  func aFieldWhoseNameIsNotATokenIsSkipped(name: String) throws {
    let feed = try HTTP1Feed.parseSplitEverywhere(name)
    #expect(feed.failure == nil)
    #expect(feed.headers == ["Content-Length: 0"])
  }

  @Test func theFoldedLinesOfASkippedFieldAreSkipped() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("skipped-field-folded")
    #expect(feed.headers == ["A: 1", "B: 3 fourth", "Content-Length: 2"])
    #expect(Self.text(feed) == "ok")
  }

  @Test(arguments: [
    "bare-lf-before-crlf-empty-line", "bare-lf-empty-line-in-crlf-head",
    "field-before-the-first-starts-with-whitespace", "field-without-colon",
    "four-digit-status-code", "lone-cr", "mixed-line-endings", "nul-in-field-value",
    "nul-in-reason-phrase",
  ])
  func malformedHeadsFail(name: String) throws {
    let feed = try HTTP1Feed.parseSplitEverywhere(name)
    #expect(feed.failure == .malformed)
  }

  @Test func statusCodesMayBeShorterThanThreeDigits() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("short-status-code")
    #expect(feed.status == 77)
    #expect(feed.statusMessage == "Seventy-seven")
  }

  @Test func theConnectionClosingAfterAWholeLineEndsTheHead() throws {
    let feed = try HTTP1Feed.parseSplitEverywhere("head-ended-by-close")
    #expect(feed.failure == nil)
    #expect(feed.headers == ["X-Header: yes"])
    #expect(feed.body.isEmpty)
  }

  @Test func someResponsesHaveNoBodyWhateverTheirHeadersSay() throws {
    let notModified = try HTTP1Feed.parseSplitEverywhere("not-modified")
    #expect(notModified.status == 304)
    #expect(notModified.body.isEmpty)
    // Its `Content-Length` declares a body that may yet follow, so the connection closes.
    #expect(!notModified.isPersistent)
    let head = try HTTP1Feed.parseSplitEverywhere("content-length", isHeadRequest: true)
    #expect(head.body.isEmpty)
  }

  @Test func theHeadIsLimited() {
    let field = Array("X-Long: \(String(repeating: "a", count: 1_000))\r\n".utf8)
    var bytes = Array("HTTP/1.1 200 OK\r\n".utf8)
    for _ in 0..<300 { bytes += field }
    let feed = HTTP1Feed.parse(bytes, cuts: [bytes.count / 2])
    #expect(feed.failure == .malformed)
    #expect(feed.status == nil)
  }

  @Test func bodyBytesArriveAsTheyCome() throws {
    var parser = HTTP1ResponseParser()
    parser.append(Array("HTTP/1.1 200 OK\r\nContent-Length: 10\r\n\r\nhel".utf8))
    guard case .head = try parser.next(isEndOfStream: false) else {
      Issue.record("no head")
      return
    }
    guard case .body(let first) = try parser.next(isEndOfStream: false) else {
      Issue.record("no body")
      return
    }
    #expect(first == Array("hel".utf8))
    let next = try parser.next(isEndOfStream: false)
    #expect(next == nil)
  }

  @Test func bytesAfterTheResponseAreNotPartOfIt() {
    var parser = HTTP1ResponseParser()
    parser.append(Array("HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nokHTTP/1.1".utf8))
    let response = try? parser.response(isEndOfStream: false)
    #expect(response?.status == 200)
    #expect(parser.unreadByteCount == 8)
  }
}
