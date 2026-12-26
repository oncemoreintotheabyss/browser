import Foundation
import ScriptEngineInterface
import Testing

@testable import WPTTestharness

/// What a frame's or popup's navigation puts on the request that fetches its document.
@MainActor
@Suite struct PageFramesTests {
  private static let fixtures = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .appending(path: "Fixtures/wpt")

  @Test func aNavigationsRequestGoesOutWithTheReferrerPolicyItsHyperlinkSet() {
    let fetcher = FixtureFileFetcher(root: Self.fixtures)
    let page = TestharnessPage(path: "frame-referrer.any.js", root: Self.fixtures)
    let fetches = PageFetches(fetcher: fetcher)
    let frames = PageFrames(page: page, timers: VirtualTimers(), fetches: fetches)
    let client = ResourceClient(url: "https://example.org/page.html", referrerPolicy: "unsafe-url")

    frames.loadFrame(
      .url("https://example.org/plain.html"),
      navigation: FrameNavigation(
        makeWindow: { nil }, finish: {}, client: client, destination: "document",
        referrerPolicy: "no-referrer"))
    frames.loadFrame(
      .url("https://example.org/other.html"),
      navigation: FrameNavigation(makeWindow: { nil }, finish: {}, client: client))

    #expect(fetcher.requests.map(\.referrerPolicy) == ["no-referrer", ""])
    #expect(fetcher.requests.map(\.client) == [client, client])
  }
}
