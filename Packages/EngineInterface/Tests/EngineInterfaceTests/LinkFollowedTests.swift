import EngineInterface
import Foundation
import Testing

/// Followed links handed to the app through the protocol, as Reader mode does.
@MainActor
struct LinkFollowedTests {
  let recordingPage = RecordingPage()
  let article = URL(string: "https://example.test/article")!
  let next = URL(string: "https://example.test/next")!

  init() {
    recordingPage.load(article)
  }

  @Test
  func `a page follows its own links unless the app asks for them`() {
    recordingPage.follow(next)

    #expect(recordingPage.currentURL == next)
  }

  @Test
  func `a followed link goes to the app, and the page stays`() {
    let page: any Page = recordingPage
    var followed: [URL] = []
    page.linkFollowed = { followed.append($0) }

    recordingPage.follow(next)

    #expect(followed == [next])
    #expect(page.currentURL == article)
  }
}
