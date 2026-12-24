import Testing

@MainActor
@Suite struct ForeignHyperlinkTests {
  @Test func svgAndMathMLLinksFollowTheirHrefWhenClicked() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("foreign-hyperlinks.js")

    #expect(
      frames.sources == [
        .url("https://example.org/dir/svg.html"), .url("https://example.org/dir/mathml.html"),
      ])
  }
}
