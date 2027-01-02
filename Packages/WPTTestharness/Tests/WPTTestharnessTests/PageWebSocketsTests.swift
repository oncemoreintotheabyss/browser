import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing

@testable import WPTTestharness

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

/// Pages whose `WebSocket` objects connect through the service their caller gives (#4230). The
/// clock moves only when a test moves it, and the connections do only what a test has them do,
/// each time the run starts to wait.
@MainActor
@Suite struct PageWebSocketsTests {
  private static let package = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  private let clock = ManualWallClock()
  private let webSockets = ScriptedWebSockets()

  private func run(
    _ path: String, webSockets: (any WebSocketConnecting)?,
    policies: (any DocumentPolicies)? = nil, fetcher: (any ResourceFetching)? = nil
  ) async throws -> TestharnessResults {
    let page = TestharnessPage(
      path: path, root: Self.package.appending(path: "Tests/Fixtures/wpt"),
      resources: Self.package.appending(path: "Suites/wpt/resources"), wallClock: clock)
    return try await page.run(
      engine: JavaScriptCoreEngine(), selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      headerRules: PermissiveHeaderRules(), urls: FoundationURLs(), encodings: PageEncodings(),
      policies: policies, webSockets: webSockets, fetcher: fetcher ?? PathEchoFetcher())
  }

  @Test func aConnectionsEventsRunInOrderBeforeALaterTimer() async throws {
    var waits: [Duration] = []
    // Each answer takes longer than an open, quiet connection is given.
    var answers: [@MainActor () -> Void] = [
      {
        webSockets.open()
        webSockets.client?.received(.text("one"))
        webSockets.client?.received(.text("two"))
      },
      { webSockets.client?.received(.text("three")) },
      { webSockets.close(code: 1000, reason: "done", wasClean: true) },
    ]
    clock.onWait = { wait in
      waits.append(wait)
      clock.move(by: answers.count == 2 ? .seconds(1) : .seconds(10))
      if !answers.isEmpty { answers.removeFirst()() }
    }

    let results = try await run("websocket-events.any.js", webSockets: webSockets)

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
    #expect(webSockets.urls == ["ws://web-platform.test:8666/echo"])
    // Opening, then open and quiet, then closing, each with what the waits before it left.
    #expect(waits == [.seconds(60), WatchedWebSockets.quietLimit, .seconds(49)])
  }

  @Test func aLaterTimerFiresAndThePageEndsWithAConnectionOpenAndQuiet() async throws {
    var waits: [Duration] = []
    clock.onWait = { wait in
      waits.append(wait)
      if waits.count == 1 { webSockets.open() } else { clock.move(by: wait) }
    }

    let results = try await run("websocket-quiet.any.js", webSockets: webSockets)

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
    #expect(webSockets.client != nil)
    // The quiet wait is paid once, however many timers fire after it.
    #expect(waits == [WatchedWebSockets.waitLimit, WatchedWebSockets.quietLimit])
  }

  @Test func aServerThatNeverAnswersDoesNotHoldTheRun() async throws {
    var waits: [Duration] = []
    clock.onWait = { wait in
      waits.append(wait)
      clock.move(by: wait)
    }

    let results = try await run("websocket-never-closes.any.js", webSockets: webSockets)

    #expect(results.harnessStatus == .timeout)
    #expect(waits == [WatchedWebSockets.waitLimit])
  }

  @Test func aServerThatNeverStopsSendingDoesNotHoldTheRun() async throws {
    var messages = 0
    clock.onWait = { _ in
      if messages == 0 { webSockets.open() }
      messages += 1
      clock.move(by: .seconds(1))
      webSockets.client?.received(.text("more"))
    }

    let results = try await run("websocket-never-closes.any.js", webSockets: webSockets)

    #expect(results.harnessStatus == .timeout)
    #expect(messages == 60)
  }

  @Test func aConnectionsEventsRunWhileAFetchWaits() async throws {
    let fetcher = HeldFetcher()
    clock.onWait = { clock.move(by: $0) }
    webSockets.onSend = { _ in fetcher.answer(0) }
    // The run waits for the fetch, which nothing answers until the connection opens.
    webSockets.onConnect = { Task { @MainActor in webSockets.open() } }

    let results = try await run(
      "websocket-during-fetch.any.js", webSockets: webSockets, fetcher: fetcher)

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
  }

  @Test func aPageWithNoConnectionsRunsAsItDoesWithoutTheService() async throws {
    var waits = 0
    clock.onWait = { _ in waits += 1 }

    let without = try await run(
      "slow-fetch-clock.any.js", webSockets: nil, fetcher: ClockedFetcher(clock: clock))
    let results = try await run(
      "slow-fetch-clock.any.js", webSockets: webSockets,
      fetcher: ClockedFetcher(clock: ManualWallClock()))

    #expect(without.harnessStatus == .completed)
    #expect(results.harnessStatus == .completed)
    #expect(without.caseResults.map(\.outcome) == [.pass, .pass, .pass])
    #expect(results.caseResults.map(\.outcome) == [.pass, .pass, .pass])
    #expect(waits == 0)
  }

  @Test func thePoliciesConnectionsReplaceTheCallers() async throws {
    let failing = FailingWebSockets()

    let results = try await run(
      "websocket-fails.any.js", webSockets: webSockets,
      policies: GivenPolicies(webSockets: failing))

    #expect(results.harnessStatus == .completed)
    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
    #expect(failing.urls == ["ws://web-platform.test:8666/echo"])
    #expect(webSockets.urls.isEmpty)
  }

  @Test func policiesThatSetNoConnectionsLeaveTheCallers() async throws {
    clock.onWait = { _ in webSockets.close(code: 1006, reason: "", wasClean: false) }

    let results = try await run(
      "websocket-fails.any.js", webSockets: webSockets, policies: GivenPolicies())

    #expect(results.caseResults.map(\.outcome) == [.pass], "\(results.caseResults)")
    #expect(webSockets.urls == ["ws://web-platform.test:8666/echo"])
  }
}
