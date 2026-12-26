import Testing

/// `noopener`, `noreferrer`, `opener`, and `referrerpolicy` on a hyperlink it follows.
///
/// https://html.spec.whatwg.org/multipage/links.html#following-hyperlinks-2
@MainActor
@Suite struct HyperlinkLinkTypeTests {
  @Test func aLinksTypesAndPolicySetTheNavigationsReferrerPolicyAndTheWindowsOpener() throws {
    let frames = ManualFrames()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    try page.run("hyperlink-link-types.js")

    #expect(frames.sources.count == 5)
    let policies = frames.navigations.map(\.referrerPolicy)
    #expect(policies == ["", "", "no-referrer", "origin", "no-referrer"])
    for (index, name) in ["blank", "opener", "noreferrer", "policy"].enumerated() {
      let url = "https://example.org/dir/\(name).html"
      try frames.load(index, page: "bindings.html", url: url, script: "link-opener.js")
    }

    #expect(
      page.messages == [
        "/dir/blank.html true", "/dir/opener.html false", "/dir/noreferrer.html true",
        "/dir/policy.html false",
      ])
  }
}
