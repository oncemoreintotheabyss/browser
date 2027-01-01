import DOM
import ScriptEngineInterface
import Testing

@MainActor
@Suite struct InitialWindowTests {
  let frames = ManualFrames()
  let page: DocumentPage

  init() throws {
    page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/page.html")
    let document = try #require(page.host.document)
    page.host.tree.dom.setOrigin(.tuple("https://example.org"), of: document)
    try page.run("initial-window-listeners.js")
  }

  @Test func whatAScriptPutOnAnInitialWindowStaysForASameOriginDocument() throws {
    for (index, path) in ["framed", "opened"].enumerated() {
      try load(index, url: "https://example.org/\(path).html", origin: "https://example.org")
    }

    #expect(
      page.messages == [
        "frame onload /framed.html", "frame once", "string function function",
        "popup onload /opened.html", "popup once", "string function function",
      ])
  }

  @Test func aDocumentOfAnotherOriginGetsNothing() throws {
    try load(0, url: "https://example.com/framed.html", origin: "https://example.com")

    #expect(page.messages == ["undefined object object"])
  }

  @Test func aLaterDocumentGetsNothing() throws {
    try load(0, url: "https://example.org/framed.html", origin: "https://example.org")
    page.messages = []
    try page.run("initial-window-again.js")
    try load(2, url: "https://example.org/again.html", origin: "https://example.org")

    #expect(page.messages == ["undefined object object"])
  }

  private func load(_ index: Int, url: String, origin: String) throws {
    try frames.load(
      index, page: "bindings.html", url: url, script: "initial-window-loaded.js",
      origin: .tuple(origin))
  }
}
