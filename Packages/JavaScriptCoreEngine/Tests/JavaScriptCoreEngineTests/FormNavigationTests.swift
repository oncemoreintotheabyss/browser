import ScriptEngineInterface
import Testing

/// The navigation a form's submission ends with.
///
/// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#form-submission-algorithm
@MainActor
@Suite struct FormNavigationTests {
  private func run(_ script: String) throws -> (DocumentPage, ManualFrames) {
    let frames = ManualFrames()
    let timers = ManualTimers()
    let page = DocumentPage(
      "bindings.html", timers: timers, urls: PageURLs(), forms: PageForms(), frames: frames,
      url: "https://example.org/dir/page.html")
    try page.run(script)
    #expect(frames.sources.isEmpty)
    timers.runAll()
    return (page, frames)
  }

  @Test func aSubmissionSendsTheEntriesAsItsMethodAndEnctypeAsk() throws {
    let (_, frames) = try run("form-navigation.js")
    let encoded = "text=a+b%0D%0Ac&upload=x.txt"

    #expect(
      frames.sources
        == [
          "get.html?\(encoded)#end", "post.html?kept", "plain.html", "parts.html", "button.html",
          "second.html?\(encoded)",
        ].map { .url("https://example.org/dir/\($0)") })
    #expect(frames.navigations.allSatisfy { $0.destination == "iframe" })
    let posts = frames.navigations.map(\.post)
    let urlEncoded = POSTResource(
      body: Array(encoded.utf8), contentType: "application/x-www-form-urlencoded")
    #expect(posts[0] == nil)
    #expect(posts[1] == urlEncoded)
    #expect(posts[2]?.body == Array("text=a b\r\nc\r\nupload=x.txt\r\n".utf8))
    #expect(posts[3]?.contentType.hasPrefix("multipart/form-data; boundary=") == true)
    #expect(posts[4] == urlEncoded)
    #expect(posts[5] == nil)
  }

  @Test func aSubmissionNavigatesTheWindowItsTargetChooses() throws {
    let (page, frames) = try run("form-navigation-windows.js")

    #expect(
      frames.sources
        == ["blank.html?", "opener.html?", "noreferrer.html?", "own.html"].map {
          .url("https://example.org/dir/\($0)")
        })
    #expect(
      frames.navigations.map(\.destination) == ["document", "document", "document", "iframe"])
    #expect(frames.navigations.map(\.referrerPolicy) == ["", "", "no-referrer", ""])
    #expect(frames.navigations.last?.post?.body == [])
    // The client is the document the form is in, here the iframe's own.
    #expect(
      frames.navigations.map(\.client?.url)
        == Array(repeating: "https://example.org/dir/page.html", count: 3) + ["about:blank"])
    #expect(page.messages == ["https://example.org/dir/page.html true"])
    for (index, name) in ["blank", "opener", "noreferrer"].enumerated() {
      let url = "https://example.org/dir/\(name).html"
      try frames.load(index, page: "bindings.html", url: url, script: "link-opener.js")
    }
    #expect(
      page.messages.dropFirst() == [
        "/dir/blank.html true", "/dir/opener.html false", "/dir/noreferrer.html true",
      ])
  }
}
