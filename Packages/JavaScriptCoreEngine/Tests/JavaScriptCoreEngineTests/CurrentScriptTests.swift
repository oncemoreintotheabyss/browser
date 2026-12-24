import ScriptEngineInterface
import Testing

@MainActor
@Suite struct CurrentScriptTests {
  @Test func aScriptElementsScriptSeesItsElementAsTheCurrentScript() throws {
    let page = DocumentPage("scripts.html")
    let document = try #require(page.host.document)
    let element = page.host.tree.dom.element(withID: "parsed", in: document)
    var script = Fixture.script("current-script.js", startLine: 1)
    script.element = element

    try page.realm.runClassicScript(script)

    #expect(page.messages == ["script parsed"])
  }

  @Test func theCurrentScriptIsNullOnceTheScriptEnds() throws {
    let page = DocumentPage("scripts.html")
    let document = try #require(page.host.document)
    var script = Fixture.script("current-script.js", startLine: 1)
    script.element = page.host.tree.dom.element(withID: "parsed", in: document)
    try page.realm.runClassicScript(script)

    try page.run("current-script.js")

    #expect(page.messages == ["script parsed", "null"])
  }

  @Test func aScriptThePageRunsThroughAPreparationSeesItsElement() throws {
    let scripts = ManualScripts()
    let page = DocumentPage(
      "scripts.html", urls: PageURLs(), url: "https://example.org/dir/page.html",
      scripts: scripts)
    try page.run("current-script-inserted.js")
    let inserted = try #require(scripts.preparations.first)

    inserted.run(Fixture.script("current-script.js", startLine: 1))

    #expect(page.messages == ["script inserted"])
  }
}
