import DOM
import ScriptEngineInterface
import Testing

/// `window.name`, and the window `window.open()` and a `target` attribute find by it (#4101).
@MainActor
@Suite struct WindowNameTests {
  private let directory = "https://example.org/dir/"

  private func page(_ frames: ManualFrames) throws -> DocumentPage {
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: directory + "page.html")
    let document = try #require(page.host.document)
    page.host.tree.dom.setOrigin(.tuple("https://example.org"), of: document)
    return page
  }

  @Test func aNameIsTheIframesThenWhatAScriptSetsAndOutlivesANavigation() throws {
    let frames = ManualFrames()
    let page = try page(frames)
    try page.run("window-name.js")
    try frames.load(
      0, page: "bindings.html", url: directory + "child.html", script: "window-name-child.js")
    try page.run("window-name-removed.js")

    #expect(
      page.messages == ["[] first true", "5 string first", "child script", "script", "[]"])
  }

  /// Web IDL's attribute getter and setter: no receiver is the accessor's own window, another
  /// realm's window is that window, and anything else throws before the value is converted.
  @Test func theAccessorActsOnTheWindowItIsCalledOn() throws {
    let page = try page(ManualFrames())
    try page.run("window-name-receiver.js")

    #expect(
      page.messages == [
        "own own own other other own", "mine theirs",
        "true/true true/true true/true true/true true/true 0 mine", "true",
      ])
  }

  @Test func openReusesTheWindowItsTargetNames() throws {
    let frames = ManualFrames()
    let page = try page(frames)
    try page.run("window-open-named.js")

    #expect(
      page.messages == [
        "popup true true", "false false false", "true true true", "true true true true true",
        "true", "true false",
      ])
    #expect(
      frames.sources == ["first.html", "second.html", "third.html"].map { .url(directory + $0) })
    #expect(frames.navigations.map(\.destination) == ["document", "document", "iframe"])
  }

  /// A window without an opener is in a group of its own, so no other finds it by name.
  @Test func aWindowWithoutAnOpenerIsNotFound() throws {
    let frames = ManualFrames()
    let page = try page(frames)
    try page.run("window-named-noopener.js")

    #expect(frames.navigations.count == 4)
    for index in 0..<4 {
      try frames.load(
        index, page: "bindings.html", url: "\(directory)\(index)", script: "window-name-opened.js",
        origin: .tuple("https://example.org"))
    }
    // The fourth click navigated the third's window, so the third's navigation was abandoned.
    #expect(page.messages == ["0 [apart] true", "1 [apart] true", "3 [apart] false"])
  }

  /// So that one site does not read what another left.
  @Test func aNameIsClearedInAnotherOriginOnlyWithoutAnOpener() throws {
    let frames = ManualFrames()
    let page = try page(frames)
    try page.run("window-named-noopener.js")
    for index in [0, 3] {
      try frames.load(
        index, page: "bindings.html", url: "https://other.example/\(index)",
        script: "window-name-opened.js", origin: .tuple("https://other.example"))
    }

    #expect(page.messages == ["0 [] true", "3 [apart] false"])
  }
}
