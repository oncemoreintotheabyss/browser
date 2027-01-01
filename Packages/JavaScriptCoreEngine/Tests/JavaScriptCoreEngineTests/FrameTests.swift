import DOM
import ScriptEngineInterface
import Testing

@MainActor
@Suite struct FrameTests {
  @Test func anIframeAScriptInsertsGetsAnAboutBlankWindowUntilItIsRemoved() throws {
    let page = DocumentPage("bindings.html")
    try page.run("frames.js")

    #expect(
      page.messages == [
        "true null null 0",
        "true true true true 1",
        "true true true true",
        "true body true true",
        "null null null null 0 body",
        "2 true true",
      ]
    )
  }

  @Test func theWindowNamesItsChildWindowsByIndexInTreeOrder() throws {
    let page = DocumentPage("bindings.html")
    try page.run("frame-indices.js")

    #expect(page.messages == ["undefined", "true true undefined true", "true undefined"])
  }

  @Test func windowsPostMessagesToEachOtherAsTasks() throws {
    let timers = ManualTimers()
    let page = DocumentPage(
      "bindings.html", timers: timers, urls: PageURLs(), url: "https://example.org/dir/page.html")
    try page.run("frame-messages.js")
    timers.runAll()
    try page.run("frame-messages-report.js")

    #expect(
      page.messages == [
        "0 SyntaxError",
        "child ping true https://example.org true, parent pong true https://example.org",
      ])
  }

  @Test func aRemovedIframesWindowsFirePagehideAndUnloadInnermostFirst() throws {
    let page = DocumentPage("bindings.html")
    try page.run("frame-unload.js")

    #expect(
      page.messages == [
        "inner pagehide PageTransitionEvent false true, inner unload false, "
          + "outer pagehide PageTransitionEvent false true, outer unload true"
      ])
  }

  @Test func aChildWindowResolvesURLsAgainstItsCreatorsBaseURL() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
    try page.run("frame-beacon.js")

    #expect(page.messages == ["about:blank true"])
    #expect(fetcher.requests.map(\.url) == ["https://example.org/dir/beacon"])
  }

  @Test func aChildWindowsRequestsGoOutFromItsDocumentsOrigin() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
    let origin = DocumentOrigin.tuple("https://example.org")
    page.host.tree.dom.setOrigin(origin, of: try #require(page.host.document))
    try page.run("frame-beacon.js")

    #expect(fetcher.requests.map(\.origin) == [origin])
  }

  @Test func aChildWindowsRequestsNameItsDocumentWithItsCreatorsReferrerPolicy() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
    page.host.referrerPolicy = "origin"
    let origin = page.host.tree.dom.origin(of: try #require(page.host.document))
    try page.run("frame-beacon.js")

    let blank = ResourceClient(
      url: "about:blank", referrerPolicy: "origin", ancestorOrigins: [origin])
    #expect(fetcher.requests.map(\.client) == [blank])
  }

  @Test func aNavigationNamesTheIframesDocumentAsItsClient() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    page.host.referrerPolicy = "no-referrer"
    try page.run("frame-src.js")

    #expect(
      frames.navigations.map(\.client) == [
        ResourceClient(url: "https://example.org/dir/page.html", referrerPolicy: "no-referrer")
      ])
  }

  @Test func anIframesSrcIsLoadedByThePageIntoANewWindowThatFiresItsLoad() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("frame-src.js")

    #expect(frames.sources == [.url("https://example.org/dir/child.html")])
    #expect(page.messages == ["https://example.org/dir/child.html 0 about:blank"])

    let loaded = try frames.load(
      0, page: "bindings.html", url: "https://example.org/dir/child.html",
      script: "frame-child.js")
    try page.run("frame-src-loaded.js")

    #expect(loaded)
    #expect(page.messages.last == "child https://example.org/dir/child.html true true true true 1")
  }

  @Test func settingAFramesLocationNavigatesItsIframe() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("frame-location.js")

    #expect(
      frames.sources == [
        .url("https://example.org/dir/first.html"), .url("https://example.org/dir/second.html"),
        .url("https://example.org/dir/third.html"), .url("https://example.org/dir/fourth.html"),
      ])
    #expect(page.messages == ["SyntaxError true about:blank"])
    let loaded = try frames.load(
      3, page: "bindings.html", url: "https://example.org/dir/fourth.html",
      script: "frame-child.js")
    #expect(loaded)
  }

  @Test func reloadingAFrameNavigatesItsIframeToItsDocumentsURL() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("frame-reload.js")
    let first = "https://example.org/dir/first.html"
    try frames.load(0, page: "bindings.html", url: first, script: "frame-child.js")

    try page.run("frame-reload-loaded.js")

    #expect(frames.sources == [.url(first), .url(first)])
  }

  @Test func clickingALinkInAFrameNavigatesTheFrameAndOnTheTopLevelPageNothing() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("frame-hyperlink.js")

    #expect(
      frames.sources == [
        .url("https://example.org/dir/linked.html"), .url("https://example.com/area.html"),
      ])
    #expect(page.messages == ["https://example.org/dir/page.html"])
  }

  @Test func aLinksTargetChoosesTheIframeItNamesOrANewWindow() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("hyperlink-target.js")

    #expect(
      frames.sources == [
        .url("https://example.org/dir/named.html"), .url("https://example.org/dir/other-case.html"),
        .url("https://example.org/dir/blank.html"),
      ])
    #expect(frames.navigations.map(\.destination) == ["iframe", "document", "document"])
  }

  @Test func aSandboxWithoutAllowSameOriginSandboxesTheNavigationsOrigin() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("frame-sandbox.js")

    #expect(frames.navigations.map(\.sandboxesOrigin) == [false, true, false, true])
  }

  @Test func aNavigationUnloadsTheDocumentItReplacesInnermostFirst() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("frame-navigation-unload.js")
    try frames.load(
      0, page: "bindings.html", url: "https://example.org/dir/child.html",
      script: "frame-child.js")
    try page.run("frame-navigation-unloaded.js")

    #expect(
      page.messages == [
        "0", "inner pagehide false, inner unload, blank pagehide false, blank unload",
      ])
  }

  @Test func iframesTheParserInsertedGetWindowsBeforeTheNextScriptRuns() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "frames.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("frames-in-markup.js")

    #expect(page.messages == ["true body 2 true"])
    #expect(frames.sources == [.url("https://example.org/dir/child.html")])
  }

  @Test func aNavigationTheIframeAbandonedLoadsNothing() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("frame-renavigate.js")

    #expect(
      frames.sources == [
        .srcdoc("<p>first"), .srcdoc("<p>first"), .url("https://example.org/dir/ignored.html"),
        .url("https://example.org/dir/gone.html"),
      ])
    var loaded: [Bool] = []
    for index in frames.navigations.indices {
      loaded.append(
        try frames.load(
          index, page: "bindings.html", url: "about:srcdoc", script: "frame-child.js"))
    }
    #expect(loaded == [false, false, false, false])
    #expect(page.messages == ["0 true"])
  }

  @Test func objectsMadeInOneRealmPassAnotherRealmsBrandChecks() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      forms: PageForms(), url: "https://example.org/dir/page.html")
    try page.run("frame-bodies.js")

    #expect(page.messages == ["true true true true 2 5"])
    let bodies = fetcher.requests.map { String(decoding: $0.body ?? [], as: UTF8.self) }
    #expect(bodies.count == 4)
    #expect(bodies.first == "hi")
    #expect(bodies.dropFirst().first == "blob")
    #expect(bodies.dropFirst(2).first?.contains("name=\"a\"\r\n\r\nb\r\n") == true)
    #expect(bodies.last == "x=y")
  }

  @Test func signalsAndEventsOfOneRealmWorkInAnother() throws {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(),
      url: "https://example.org/dir/page.html")
    try page.run("frame-signals.js")

    #expect(page.messages == ["true stop true ping parent:abort child:abort:true"])
  }
}
