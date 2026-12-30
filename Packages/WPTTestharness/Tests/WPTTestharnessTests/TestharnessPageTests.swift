import ConformanceRunner
import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing
import WPTTestharness

/// Selectors that never parse: the fixture pages do not use them.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

@MainActor
@Suite struct TestharnessPageTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private func page(_ name: String) -> TestharnessPage {
    TestharnessPage(
      path: name,
      root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"))
  }

  private func run(_ name: String) throws -> TestharnessResults {
    try page(name).run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle())
  }

  @Test func subtestsThatReadThePagePassAndFailOnTheirOwn() throws {
    let results = try run("dom-checks.html")

    #expect(
      results.caseResults == [
        CaseResult(id: "passes without the DOM", outcome: .pass),
        CaseResult(id: "reads an element by its ID", outcome: .pass),
        CaseResult(
          id: "fails",
          outcome: .fail(
            expected: "PASS", actual: "assert_equals: expected \"other\" but got \"text\"")),
      ]
    )
  }

  @Test(.timeLimit(.minutes(1)))
  func aPageThatNavigatesAFrameWithoutEndTimesOut() throws {
    let results = try run("endless-frame.html")

    #expect(results.harnessStatus == .timeout)
    #expect(results.caseResults.first?.outcome == .error("TIMEOUT"))
  }

  @Test func timersPromisesAndTheLoadEventRun() throws {
    let results = try run("asynchronous.html")

    #expect(results.harnessStatus == .completed)
    #expect(results.subtests.map(\.status) == [.pass, .pass, .pass])
  }

  @Test func anIframesSrcOrSrcdocLoadsIntoItsWindowFromTheCheckout() throws {
    let results = try page("frames.html").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs())

    #expect(results.harnessStatus == .completed)
    #expect(
      results.caseResults.map(\.outcome) == [.pass, .pass, .pass, .pass], "\(results.caseResults)")
  }

  @Test func aScriptInsertedByAScriptRunsFromTheCheckout() throws {
    let results = try page("inserted-scripts.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs())

    #expect(results.harnessStatus == .completed)
    #expect(
      results.caseResults.map(\.outcome) == Array(repeating: .pass, count: 6),
      "\(results.caseResults)")
  }

  @Test func aScriptInsertedByAScriptIsFetchedAsAScript() async throws {
    let fetcher = FixtureFileFetcher(root: Self.package.appending(path: "Tests/Fixtures/wpt"))
    let results = try await page("inserted-scripts.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), encodings: PageEncodings(), fetcher: fetcher)

    #expect(results.harnessStatus == .completed)
    #expect(
      results.caseResults.map(\.outcome) == Array(repeating: .pass, count: 6),
      "\(results.caseResults)")
    let request = try #require(fetcher.requests.first { $0.url.hasSuffix("/inserted.js") })
    #expect(request.destination == "script")
    #expect(request.mode == "no-cors")
    #expect(request.credentials == "include")
    #expect(request.origin == .tuple("http://web-platform.test:8000"))
  }

  @Test func anInsertedScriptIsDecodedByItsContentTypeHeadersCombined() async throws {
    let fetcher = FixtureFileFetcher(root: Self.package.appending(path: "Tests/Fixtures/wpt"))
    let mimeTypes = RecordingMIMETypes()
    _ = try await page("inserted-scripts.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), mimeTypes: mimeTypes, encodings: PageEncodings(), fetcher: fetcher)

    #expect(
      mimeTypes.contentTypes.contains("text/javascript;charset=windows-1252, text/javascript"),
      "\(mimeTypes.contentTypes)")
  }

  @Test func thePagesClockMovesWithItsTimers() throws {
    let results = try run("virtual-clock.html")

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass, .pass, .pass, .pass])
  }

  @Test func aSubtestThatNeverFinishesTimesOutWithTheHarness() throws {
    let results = try run("times-out.html")

    #expect(
      results.caseResults == [
        CaseResult(id: "finishes", outcome: .pass),
        CaseResult(id: "never finishes", outcome: .error("TIMEOUT")),
        CaseResult(id: TestharnessResults.harnessCaseID, outcome: .error("harness timed out")),
      ]
    )
  }

  @Test func aScriptTestRunsInThePageTheServerWrapsItIn() throws {
    let results = try run("script-test.any.js")

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.allSatisfy { $0.outcome == .pass }, "\(results.caseResults)")
    #expect(results.subtests.count == 2)
    #expect(page("script-test.any.js").url.hasSuffix("/script-test.any.html"))
  }

  @Test func theServersSubstitutionsApplyWhereTheServerWouldApplyThem() throws {
    let results = try run("substitutions.sub.any.js")

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.allSatisfy { $0.outcome == .pass }, "\(results.caseResults)")
    #expect(results.subtests.count == 5)
  }

  @Test func aSubstitutedFileReadsItsOwnRequest() throws {
    let results = try run("request-substitutions.sub.html")

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.allSatisfy { $0.outcome == .pass }, "\(results.caseResults)")
    #expect(results.subtests.count == 3)
  }

  @Test func theWebIDLParserIsTheScriptTheServerRewritesItsPathTo() throws {
    let results = try run("webidl-parser.any.js")

    #expect(
      results.caseResults == [
        CaseResult(id: "the server's WebIDL parser is loaded", outcome: .pass)
      ])
  }

  @Test func thePagesHeaderRulesReachItsRealm() throws {
    let results = try page("headers.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules())

    #expect(results.caseResults.map(\.outcome) == [.pass])
  }

  @Test func thePagesURLPatternsReachItsRealm() throws {
    let results = try page("url-patterns.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urlPatterns: FixedURLPatterns())

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
  }

  @Test func thePagesStyleDeclarationsReachItsRealm() throws {
    let results = try page("style-declarations.html").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      styleDeclarations: FixedStyleDeclarations())

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
  }

  @Test func thePagesFetchesGoToTheFetcherItsCallerGives() async throws {
    let results = try await page("fetches.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      fetcher: PathEchoFetcher())

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass, .pass], "\(results.caseResults)")
  }

  @Test func aCheckoutFetcherServesTheCheckoutsFilesAsTheServerWould() async throws {
    let page = page("checkout-fetches.any.js")
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      fetcher: CheckoutFetcher(page: page))

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass, .pass, .pass], "\(results.caseResults)")
  }

  @Test func thePagesImagesDecodeThroughTheDecoderItsCallerGives() async throws {
    let fetcher = FixtureFileFetcher(root: Self.package.appending(path: "Tests/Fixtures/wpt"))
    let results = try await page("images.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), encodings: PageEncodings(), images: TextSizeImages(),
      fetcher: fetcher)

    #expect(results.caseResults.map(\.outcome) == [.pass, .pass], "\(results.caseResults)")
  }

  @Test func anIframesDocumentIsFetchedByThePagesFetcher() async throws {
    let results = try await page("fetched-frames.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), encodings: PageEncodings(), fetcher: PathEchoFetcher())

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
  }

  @Test func eachFramesDocumentHasTheOriginOfItsURL() async throws {
    let fetcher = FixtureFileFetcher(root: Self.package.appending(path: "Tests/Fixtures/wpt"))
    let results = try await page("frame-origins.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      fetcher: fetcher)

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
    let origins = Dictionary(
      fetcher.requests.map { (URL(string: $0.url)?.lastPathComponent ?? "", $0.origin) },
      uniquingKeysWith: { first, _ in first })
    #expect(origins["from-page"] == .tuple("http://web-platform.test:8000"))
    #expect(origins["from-remote-frame"] == .tuple("http://www1.web-platform.test:8000"))
    #expect(isOpaque(origins["from-data-frame"] ?? nil))
    #expect(isOpaque(origins["from-sandboxed-frame"] ?? nil))
  }

  @Test func anIframesDocumentIsFetchedAsAnIframeNavigation() async throws {
    let fetcher = FixtureFileFetcher(root: Self.package.appending(path: "Tests/Fixtures/wpt"))
    _ = try await page("frame-origins.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      fetcher: fetcher)

    let request = try #require(fetcher.requests.first { $0.url.hasSuffix("/fetching-frame.html") })
    #expect(request.destination == "iframe")
    #expect(request.mode == "navigate")
  }

  private func isOpaque(_ origin: DocumentOrigin?) -> Bool {
    guard case .opaque = origin else { return false }
    return true
  }

  @Test func aTimerAFewMillisecondsOffFiresWhileAFetchWaits() async throws {
    let results = try await page("slow-fetch-due-timer.any.js").run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      fetcher: SlowFetcher())

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass, .pass, .pass], "\(results.caseResults)")
  }

  @Test func thePagesCookieStoreGoesToTheCookiesItsCallerGives() async throws {
    let page = TestharnessPage(
      path: "cookies.https.any.js", root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"),
      origin: TestharnessPage.secureOrigin)
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      cookieStore: LaterCookies(), fetcher: PathEchoFetcher())

    #expect(page.url == "https://web-platform.test:8443/cookies.https.any.html")
    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass, .pass], "\(results.caseResults)")
  }

  @Test func thePagesDocumentCookieGoesToTheCookiesItsCallerGives() async throws {
    let page = TestharnessPage(
      path: "document-cookie.any.js", root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"))
    let results = try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      urls: FoundationURLs(), documentCookies: KeptDocumentCookies(), fetcher: PathEchoFetcher())

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
  }

  @Test func anUncaughtExceptionIsAnErrorOfThePage() throws {
    let results = try run("missing-api.html")

    #expect(results.subtests.map(\.name) == ["registered before the error"])
    #expect(results.caseResults.last?.id == TestharnessResults.harnessCaseID)
    #expect(results.caseResults.last?.outcome.isFailure == true)
  }
}
