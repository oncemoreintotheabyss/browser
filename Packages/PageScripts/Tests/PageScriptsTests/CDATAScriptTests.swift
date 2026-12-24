import DOM
import DocumentParser
import PageScripts
import ScriptEngineInterface
import Testing

/// A realm that records the text of what it was asked to run.
@MainActor
private final class TextRecordingRealm: ScriptRealm {
  var texts: [String] = []

  func runClassicScript(_ script: ScriptSource) throws(ScriptError) {
    texts.append(script.text)
  }
}

/// An inline script's text is its child text content, the data of its Text children, and a
/// CDATA section in an XML document is one of them.
@MainActor
@Suite struct CDATAScriptTests {
  @Test func anInlineScriptsTextIncludesItsCDATASections() {
    let realm = TextRecordingRealm()
    var runner = PageScriptRunner(
      realm: realm, documentURL: "https://example.org/cdata-script.xhtml", externalScripts: [:],
      reportError: { _ in })
    var tree = DocumentTree()
    _ = tree.parseXMLDocument(Fixture.page("cdata-script.xhtml"), scripts: &runner)

    #expect(realm.texts == ["log(\"before\");log(1 < 2);log(\"after\")"])
  }
}
