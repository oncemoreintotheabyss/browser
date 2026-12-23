import ScriptEngineInterface
import Testing

@MainActor
@Suite struct ScriptElementTests {
  @Test func aScriptElementAScriptConnectsGoesToThePageOnce() throws {
    let scripts = ManualScripts()
    let page = DocumentPage(
      "scripts.html", urls: PageURLs(), url: "https://example.org/dir/page.html",
      scripts: scripts)
    try page.run("script-elements.js")

    #expect(
      scripts.preparations.map(\.sourceURL) == [nil, "https://example.org/dir/a.js", nil])
  }

  @Test func thePageRunsAScriptAndFiresItsEventsThroughThePreparation() throws {
    let scripts = ManualScripts()
    let page = DocumentPage(
      "scripts.html", urls: PageURLs(), url: "https://example.org/dir/page.html",
      scripts: scripts)
    try page.run("script-elements.js")
    let external = try #require(scripts.preparations.dropFirst().first)

    external.run(ScriptSource(text: "console.log('ran');", url: "https://example.org/dir/a.js"))
    external.fireLoad()
    external.fireError()

    #expect(page.messages == ["ran", "load true", "error true"])
  }
}
