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
    let frames = DocumentFrames(
      frames: PageFrames(page: page, timers: VirtualTimers(), fetches: fetches))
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

  @Test func aNavigationsRequestCarriesTheBlobItsURLNamed() {
    let fetcher = FixtureFileFetcher(root: Self.fixtures)
    let page = TestharnessPage(path: "frame-referrer.any.js", root: Self.fixtures)
    let frames = DocumentFrames(
      frames: PageFrames(
        page: page, timers: VirtualTimers(), fetches: PageFetches(fetcher: fetcher)))
    let blob = ResourceBlob(bytes: Array("<p>Hi".utf8), type: "text/html")
    let url = "blob:https://example.org/6d1f1c7e-0d6f-4c7e-9d0e-3b1f8a5c2e47"

    for entry in [blob, nil] {
      frames.loadFrame(
        .url(url),
        navigation: FrameNavigation(makeWindow: { nil }, finish: {}, blobURLEntry: entry))
    }

    #expect(fetcher.requests.map(\.blobURLEntry) == [blob, nil])
  }

  @Test func aSubmissionsRequestPostsItsBody() {
    let fetcher = FixtureFileFetcher(root: Self.fixtures)
    let page = TestharnessPage(path: "frame-referrer.any.js", root: Self.fixtures)
    let frames = DocumentFrames(
      frames: PageFrames(
        page: page, timers: VirtualTimers(), fetches: PageFetches(fetcher: fetcher)))
    let submission = POSTResource(body: Array("a=b".utf8), contentType: "text/plain")

    for post in [submission, nil] {
      frames.loadFrame(
        .url("https://example.org/plain.html"),
        navigation: FrameNavigation(makeWindow: { nil }, finish: {}, post: post))
    }

    #expect(fetcher.requests.map(\.method) == ["POST", "GET"])
    #expect(fetcher.requests.map(\.body) == [submission.body, nil])
    #expect(
      fetcher.requests.map(\.headers) == [
        [HeaderEntry(name: "Content-Type", value: "text/plain")], [],
      ])
  }
}
