import EngineInterface
import Foundation
import Testing

@testable import WebKitEngine

/// Holding a WebKit page's sound, with fixtures that have a silent one.
///
/// WebKit plays nothing on a page in no window, as here, but a sound asked
/// to play stops being paused, and suspending pauses and refuses it.
@MainActor
struct WebKitMediaTests {
  let page = WebKitPage()

  @Test
  func `suspending pauses what is playing, and lifting it plays on`() async throws {
    try await load(.media)
    await askToPlay()
    #expect(await becomes(paused: false))

    page.isMediaSuspended = true
    #expect(await becomes(paused: true))

    page.isMediaSuspended = false
    #expect(await becomes(paused: false))
  }

  @Test
  func `a page suspended before it loads refuses to play, and so does the next`() async throws {
    page.isMediaSuspended = true

    for fixture in [Fixture.media, .otherMedia] {
      try await load(fixture)
      await askToPlay()
      #expect(await isPaused() == true)
    }

    page.isMediaSuspended = false
    #expect(await becomes(paused: false, asking: true))
  }

  @Test
  func `the last of several changes at once is the one that holds`() async throws {
    try await load(.media)
    await askToPlay()
    #expect(await becomes(paused: false))

    page.isMediaSuspended = true
    page.isMediaSuspended = false
    page.isMediaSuspended = true

    #expect(await becomes(paused: true))
    await askToPlay()
    #expect(await isPaused() == true)
  }

  private func load(_ fixture: Fixture) async throws {
    page.load(fixture.url)
    try await wait { page.title == fixture.title && !page.isLoading }
  }

  private func askToPlay() async {
    _ = await page.callFindScript(
      "document.querySelector('audio').play().catch(() => {});", [:])
  }

  private func isPaused() async -> Bool? {
    await page.callFindScript("return document.querySelector('audio').paused;", [:]) as? Bool
  }

  /// Whether the sound is paused, or not, as `expected` within ten seconds,
  /// asking it to play each time it is not if `asking`.
  private func becomes(paused expected: Bool, asking: Bool = false) async -> Bool {
    let deadline = ContinuousClock.now + .seconds(10)
    while ContinuousClock.now < deadline {
      if asking { await askToPlay() }
      if await isPaused() == expected { return true }
      try? await Task.sleep(for: .milliseconds(20))
    }
    return false
  }
}
