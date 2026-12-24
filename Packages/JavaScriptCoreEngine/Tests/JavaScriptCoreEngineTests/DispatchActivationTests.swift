import Testing

@MainActor
@Suite struct DispatchActivationTests {
  @Test func aScriptsClickMouseEventRunsTheActivationBehaviorUnlessCanceled() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("dispatch-activation.js")

    #expect(
      page.messages == [
        "mouse true submit:go",
        "bubbling from a child true submit:go",
        "not bubbling from a child true none",
        "plain event true none",
        "other type true none",
        "disabled true none",
        "canceled false none",
      ])
    #expect(frames.sources == [.url("https://example.org/dir/dispatched.html")])
  }
}
