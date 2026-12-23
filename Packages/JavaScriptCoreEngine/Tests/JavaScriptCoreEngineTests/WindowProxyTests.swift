import Testing

@MainActor
@Suite struct WindowProxyTests {
  @Test func anIframesWindowIsTheSameObjectBeforeAndAfterItsNavigation() throws {
    let timers = ManualTimers()
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", timers: timers, urls: PageURLs(), frames: frames,
      url: "https://example.org/dir/page.html")
    try page.run("frame-window-proxy.js")
    try frames.load(
      0, page: "bindings.html", url: "about:srcdoc", script: "frame-window-proxy-child.js")
    timers.runAll()
    try page.run("frame-window-proxy-loaded.js")

    #expect(
      page.messages == [
        "true true child true true true true [object Window] true hello true",
        "null child",
      ])
  }
}
