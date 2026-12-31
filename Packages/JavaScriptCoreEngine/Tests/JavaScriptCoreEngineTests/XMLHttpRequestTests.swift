import ScriptEngineInterface
import Testing

@MainActor
@Suite struct XMLHttpRequestTests {
  private func makePage(fetcher: ManualFetcher?, timers: ManualTimers? = nil) -> DocumentPage {
    DocumentPage(
      "bindings.html", timers: timers, headerRules: FakeHeaderRules(), urls: PageURLs(),
      fetcher: fetcher, forms: PageForms(), mimeTypes: PageMIMETypes(),
      url: "https://example.org/dir/page.html")
  }

  @Test func sendHandsTheRequestToThePageFetcher() throws {
    let fetcher = ManualFetcher()
    try makePage(fetcher: fetcher, timers: ManualTimers()).run("xhr.js")

    let request = try #require(fetcher.requests.first)
    let headers = request.headers.map { "\($0.name): \($0.value)" }
    #expect(request.method == "POST")
    #expect(request.url == "https://example.org/dir/data.json")
    #expect(headers == ["X-A: 1, 2", "Content-Type: text/plain;charset=UTF-8"])
    #expect(request.body == Array("hi".utf8))
    #expect(request.mode == "cors")
    #expect(request.credentials == "same-origin")
    #expect(fetcher.requests[1].method == "GET")
    #expect(fetcher.requests[1].body == nil)
  }

  @Test func aRequestOfARemovedWindowCannotBeOpened() throws {
    let page = makePage(fetcher: ManualFetcher())
    try page.run("xhr-detached-window.js")

    #expect(page.messages == ["InvalidStateError true"])
  }

  @Test func anUploadListenerAsksForACORSPreflight() throws {
    let fetcher = ManualFetcher()
    try makePage(fetcher: fetcher, timers: ManualTimers()).run("xhr-upload-listener.js")

    #expect(fetcher.requests.map(\.usesCORSPreflight) == [true, false, false, false])
  }

  @Test func anAuthorsCharsetBecomesUTF8ForAStringOrURLSearchParamsBody() throws {
    let fetcher = ManualFetcher()
    try makePage(fetcher: fetcher, timers: ManualTimers()).run("xhr-content-type-charset.js")

    let types = fetcher.requests.map { request in
      request.headers.first { $0.name.lowercased() == "content-type" }?.value
    }
    #expect(
      types == [
        "text/plain;charset=UTF-8", "text/plain;charset=utf-8", "text/plain;charset=latin1",
        "application/xml;charset=UTF-8",
      ])
  }

  /// Web IDL converts send()'s argument before the method's steps (WPT
  /// `xhr/send-data-unexpected-tostring.htm`).
  @Test func sendConvertsItsArgumentBeforeCheckingTheRequestsState() throws {
    let fetcher = ManualFetcher()
    let page = makePage(fetcher: fetcher, timers: ManualTimers())
    try page.run("xhr-send-conversion.js")

    #expect(page.messages == ["InvalidStateError"])
    #expect(fetcher.requests.map(\.body) == [Array("inner".utf8)])
  }

  @Test func openSetsTheUserNameAndPasswordOnTheURL() throws {
    let fetcher = ManualFetcher()
    try makePage(fetcher: fetcher, timers: ManualTimers()).run("xhr-open-credentials.js")

    #expect(
      fetcher.requests.map(\.url) == [
        "https://user:pass@example.org/dir/data.txt", "https://a:secret@example.org/data.txt",
        "https://example.org/dir/data.txt",
      ])
    #expect(fetcher.requests.map(\.usesURLCredentials) == [true, true, false])
  }

  @Test func eventsFollowTheRequestToItsEnd() throws {
    let fetcher = ManualFetcher()
    let timers = ManualTimers()
    let page = makePage(fetcher: fetcher, timers: timers)
    try page.run("xhr.js")
    let body = Array(#"{"answer":42}"#.utf8)
    let response = ResourceResponse(
      status: 200, statusText: "OK",
      headers: [
        HeaderEntry(name: "Content-Type", value: "application/json"),
        HeaderEntry(name: "X-B", value: "b"),
      ],
      body: body, urlList: ["https://example.org/dir/data.json#top"])

    fetcher.answer(0, with: response)
    fetcher.answer(1, with: response)
    fetcher.answer(2, with: nil)
    timers.runAll()

    #expect(
      page.messages == [
        "unsent 0 0 \"\" [object XMLHttpRequestUpload]",
        "open SecurityError",
        "open SyntaxError",
        "open SyntaxError",
        "abort 4",
        "after abort 0",
        "sync NetworkError 4",
        "progress 1.5",
        "readystatechange 1 | loadstart 0 0 false | readystatechange 2 | readystatechange 3 "
          + "| progress 13 0 false | readystatechange 4 | load 13 0 false",
        "done 200 OK https://example.org/dir/data.json application/json",
        "\"content-type: application/json\\r\\nx-b: b\\r\\n\"",
        "text {\"answer\":42}",
        "json 42 json",
        "error error 4 0",
        "timeout ProgressEvent 4",
      ]
    )
  }

  /// The length is the `Content-Length`'s: not known when the body outgrows it, or when it
  /// counts encoded bytes.
  @Test func progressEventsTellTheContentLength() throws {
    let fetcher = ManualFetcher()
    let page = makePage(fetcher: fetcher)
    try page.run("xhr-content-length.js")

    let length = HeaderEntry(name: "Content-Length", value: "5")
    let encoding = HeaderEntry(name: "Content-Encoding", value: "gzip")
    for (index, (headers, count)) in [([length], 5), ([length], 6), ([length, encoding], 1)]
      .enumerated()
    {
      let body = [UInt8](repeating: 1, count: count)
      fetcher.answer(
        index, with: ResourceResponse(status: 200, headers: headers, body: body, urlList: []))
    }

    #expect(
      page.messages == [
        "known progress 5 5 true", "known load 5 5 true",
        "known loadend 5 5 true",
        "longer progress 6 0 false", "longer load 6 0 false",
        "longer loadend 6 0 false",
        "encoded progress 1 0 false", "encoded load 1 0 false",
        "encoded loadend 1 0 false",
      ])
  }

  @Test func aSynchronousRequestIsAnsweredBeforeSendReturns() throws {
    let fetcher = ManualFetcher()
    fetcher.synchronousAnswer = ResourceResponse(
      status: 200, statusText: "OK", headers: [], body: Array("answered".utf8),
      urlList: ["https://example.org/dir/data.json"])
    let page = makePage(fetcher: fetcher)
    try page.run("xhr-sync.js")

    let request = try #require(fetcher.requests.first)
    let contentType = request.headers.first { $0.name == "Content-Type" }?.value
    #expect(contentType == "text/html;charset=UTF-8")
    #expect(fetcher.requests.count == 1)
    #expect(
      page.messages == [
        "sync 4 200 answered",
        "readystatechange 1 | readystatechange 4 | load | loadend",
        "enumerable true",
      ]
    )
  }

  /// https://xhr.spec.whatwg.org/#text-response decodes with the Encoding Standard's
  /// "decode", where a byte order mark wins over the charset (WPT
  /// `xhr/responsetext-decoding.htm`).
  @Test(
    arguments: [
      ([0xFE, 0xFF, 0x00, 0x41], "\"A\""),
      ([0xFE, 0xFF, 0xFE, 0xFF], "\"\u{FEFF}\""),
      ([0xFF, 0xFE, 0x41, 0x00], "\"A\""),
      ([0xEF, 0xBB, 0xBF, 0x41], "\"A\""),
    ] as [([UInt8], String)])
  func aByteOrderMarkDecidesTheTextsEncoding(body: [UInt8], text: String) throws {
    let fetcher = ManualFetcher()
    fetcher.synchronousAnswer = ResourceResponse(
      status: 200, statusText: "OK",
      headers: [HeaderEntry(name: "Content-Type", value: "text/plain;charset=windows-1252")],
      body: body, urlList: ["https://example.org/dir/data.txt"])
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      mimeTypes: PageMIMETypes(), encodings: PageEncodings(),
      url: "https://example.org/dir/page.html")
    try page.run("xhr-bom.js")

    #expect(page.messages == [text])
  }

  /// https://xhr.spec.whatwg.org/#dom-xmlhttprequest-getallresponseheaders sorts by the
  /// legacy-uppercased name, so `_` sorts after letters (WPT `xhr/getallresponseheaders.htm`).
  @Test func allResponseHeadersSortByTheirUppercasedNames() throws {
    let fetcher = ManualFetcher()
    let headers = [
      ("foo-TEST", "1"), ("FOO-test", "2"), ("__Custom", "token"), ("ALSO-here", "Mr. PB"),
      ("ewok", "lego"),
    ]
    fetcher.synchronousAnswer = ResourceResponse(
      status: 200, statusText: "OK", headers: headers.map { HeaderEntry(name: $0, value: $1) },
      body: [], urlList: ["https://example.org/dir/headers.asis"])
    let page = makePage(fetcher: fetcher)
    try page.run("xhr-all-headers.js")

    #expect(
      page.messages == [
        #""also-here: Mr. PB\r\newok: lego\r\nfoo-test: 1, 2\r\n__custom: token\r\n""#
      ])
  }

  @Test func theTextIsDecodedByThePagesEncodings() throws {
    let fetcher = ManualFetcher()
    fetcher.synchronousAnswer = ResourceResponse(
      status: 200, statusText: "OK",
      headers: [HeaderEntry(name: "Content-Type", value: "text/plain;charset=windows-1252")],
      body: [0xFE, 0xFF, 0x00, 0x41], urlList: ["https://example.org/dir/data.txt"])
    let encodings = RecordingEncodings()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      mimeTypes: PageMIMETypes(), encodings: encodings,
      url: "https://example.org/dir/page.html")
    try page.run("xhr-bom.js")

    #expect(page.messages == ["\"A\""])
    #expect(encodings.fallbackLabels == ["windows-1252"])
  }

  /// https://xhr.spec.whatwg.org/#final-charset takes the response's charset when the
  /// override MIME type has none (WPT `xhr/overridemimetype-edge-cases.window.js`).
  @Test func anOverrideWithoutACharsetKeepsTheResponsesCharset() throws {
    let fetcher = ManualFetcher()
    fetcher.synchronousAnswer = ResourceResponse(
      status: 200, statusText: "OK",
      headers: [HeaderEntry(name: "Content-Type", value: "text/plain;charset=windows-1252")],
      body: [0xC2, 0xF0], urlList: ["https://example.org/dir/data.txt"])
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      mimeTypes: PageMIMETypes(), encodings: PageEncodings(),
      url: "https://example.org/dir/page.html")
    try page.run("xhr-override-without-charset.js")

    #expect(page.messages == ["\"Âð\""])
  }

  @Test func aRealmWithoutAFetcherHasNoXMLHttpRequest() throws {
    let page = makePage(fetcher: nil)
    try page.run("no-xhr.js")

    #expect(page.messages == ["undefined"])
  }
}
