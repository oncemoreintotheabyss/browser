import DOM
import DocumentParser
import Foundation
import PageScripts
import ScriptEngineInterface
import Testing

/// A realm that records what it was asked to run, and throws for a script that starts
/// with `throw`.
@MainActor
private final class RecordingRealm: ScriptRealm {
  var ran: [ScriptSource] = []

  func runClassicScript(_ script: ScriptSource) throws(ScriptError) {
    ran.append(script)
    if script.text.hasPrefix("throw") { throw ScriptError(message: script.text) }
  }
}

@MainActor
@Suite struct PageScriptRunnerTests {
  let documentURL = "https://example.org/script-kinds.html"
  let externalScripts = [
    "async.js": ScriptSource(text: "log(\"async\")", url: "https://example.org/async.js"),
    "blocking.js": ScriptSource(text: "log(\"blocking\")", url: "https://example.org/blocking.js"),
    "deferred.js": ScriptSource(text: "log(\"deferred\")", url: "https://example.org/deferred.js"),
  ]

  @discardableResult
  private func parse(
    realm: RecordingRealm, errors: inout [ScriptError],
    allowsInlineScript: @escaping @MainActor (NodeID, String, DOMTree) -> Bool = { _, _, _ in
      true
    }
  ) -> DocumentTree {
    var reported: [ScriptError] = []
    var runner = PageScriptRunner(
      realm: realm,
      documentURL: documentURL,
      externalScripts: externalScripts,
      reportError: { reported.append($0) },
      allowsInlineScript: allowsInlineScript
    )
    var tree = DocumentTree()
    let html = Fixture.page("script-kinds.html")
    _ = tree.parseDocument(html, isScriptingEnabled: true, scripts: &runner)
    runner.finishParsing()
    errors = reported
    return tree
  }

  @Test func runsClassicScriptsInOrderAndDeferredAndAsyncOnesAfterParsing() {
    let realm = RecordingRealm()
    var errors: [ScriptError] = []
    parse(realm: realm, errors: &errors)

    #expect(
      realm.ran.map(\.text) == [
        "log(\"inline\")",
        "log(\"blocking\")",
        "log(\"type with spaces\")",
        "log(\"language\")",
        "throw \"thrown\"",
        "log(\"after the throw\")",
        "log(\"blocking\")",
        "log(\"deferred\")",
        "log(\"async\")",
      ]
    )
  }

  @Test func anInlineScriptIsKnownByTheDocumentAndItsLine() throws {
    let realm = RecordingRealm()
    var errors: [ScriptError] = []
    parse(realm: realm, errors: &errors)
    let inline = try #require(realm.ran.first)

    #expect(inline.text == "log(\"inline\")" && inline.url == documentURL && inline.startLine == 3)
  }

  @Test func eachScriptRunsAsItsElements() {
    let realm = RecordingRealm()
    var errors: [ScriptError] = []
    let tree = parse(realm: realm, errors: &errors)

    let elements = realm.ran.map { script in
      script.element.map { tree.dom.attribute("src", of: $0) ?? tree.dom.textContent(of: $0) }
    }

    #expect(
      elements == [
        "log(\"inline\")", "blocking.js", "log(\"type with spaces\")", "log(\"language\")",
        "throw \"thrown\"", "log(\"after the throw\")", "blocking.js", "deferred.js", "async.js",
      ])
  }

  @Test func anInlineScriptRunsOnlyWhenAllowed() {
    let realm = RecordingRealm()
    var errors: [ScriptError] = []
    var asked: [String] = []
    parse(realm: realm, errors: &errors) { script, text, dom in
      asked.append("\(dom.localName(of: script) ?? "") \(text)")
      return text != "log(\"inline\")"
    }

    #expect(
      asked == [
        "script log(\"inline\")", "script log(\"type with spaces\")", "script log(\"language\")",
        "script throw \"thrown\"", "script log(\"after the throw\")",
      ]
    )
    #expect(
      realm.ran.map(\.text) == [
        "log(\"blocking\")",
        "log(\"type with spaces\")",
        "log(\"language\")",
        "throw \"thrown\"",
        "log(\"after the throw\")",
        "log(\"blocking\")",
        "log(\"deferred\")",
        "log(\"async\")",
      ]
    )
  }

  @Test func anUncaughtExceptionIsReportedAndScriptsGoOn() {
    let realm = RecordingRealm()
    var errors: [ScriptError] = []
    parse(realm: realm, errors: &errors)

    #expect(errors == [ScriptError(message: "throw \"thrown\"")])
  }

  @Test func findsTheExternalScriptsToFetchOnceEachInTreeOrder() {
    var tree = DocumentTree()
    let document = tree.parseDocument(Fixture.page("script-kinds.html"))

    #expect(
      ExternalScripts.sources(in: tree, document: document)
        == ["deferred.js", "async.js", "blocking.js", "missing.js"]
    )
  }
}

/// A page under `Tests/Fixtures/Pages`.
enum Fixture {
  static func page(_ name: String) -> String {
    let folder = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let file = folder.appending(path: "Fixtures/Pages/\(name)")
    guard let text = try? String(contentsOf: file, encoding: .utf8) else {
      preconditionFailure("No fixture at \(file.path(percentEncoded: false))")
    }
    return text
  }
}
