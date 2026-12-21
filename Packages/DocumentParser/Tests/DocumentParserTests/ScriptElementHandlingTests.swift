import DOM
import DocumentParser
import Foundation
import Infra
import Testing

/// Records each script the parser pauses at, with what the document held at that moment.
private struct RecordingScripts: ScriptElementHandling {
  struct Pause: Equatable {
    var text: String
    var source: String?
    var startLine: Int?
    var paragraphsSoFar: [String]
  }

  var pauses: [Pause] = []

  mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree) {
    let document = tree.dom.nodeDocument(of: script)
    let paragraphs = tree.dom.descendants(of: document).filter { tree.dom.localName(of: $0) == "p" }
    pauses.append(
      Pause(
        text: tree.dom.textContent(of: script) ?? "",
        source: tree.dom.attribute("src", of: script),
        startLine: startLine,
        paragraphsSoFar: paragraphs.compactMap { tree.dom.attribute("id", of: $0) }
      )
    )
  }
}

/// Appends a paragraph after the script it runs at, the way `document.body.appendChild` would.
private struct AppendingScripts: ScriptElementHandling {
  mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree) {
    let document = tree.dom.nodeDocument(of: script)
    guard let parent = tree.dom.parent(of: script) else { return }
    let paragraph = tree.dom.createElement(localName: "p", namespace: .htmlNamespace, in: document)
    tree.dom.setAttribute(Attribute(localName: "id", value: "added"), on: paragraph)
    _ = try? tree.dom.append(paragraph, to: parent)
  }
}

@Suite struct ScriptElementHandlingTests {
  let html = Fixture.text("Scripts/two-scripts.html")

  @Test func pausesAtEachScriptInOrderWithOnlyWhatCameBeforeIt() {
    var tree = DocumentTree()
    var scripts = RecordingScripts()
    _ = tree.parseDocument(html, isScriptingEnabled: true, scripts: &scripts)

    #expect(
      scripts.pauses == [
        .init(text: "one()", source: nil, startLine: 4, paragraphsSoFar: ["first"]),
        .init(text: "", source: "two.js", startLine: 6, paragraphsSoFar: ["first", "second"]),
      ]
    )
  }

  @Test func whatAScriptChangesIsInTheTreeBeforeParsingGoesOn() {
    var tree = DocumentTree()
    var scripts = AppendingScripts()
    let document = tree.parseDocument(html, isScriptingEnabled: true, scripts: &scripts)
    let ids = tree.dom.descendants(of: document)
      .filter { tree.dom.localName(of: $0) == "p" }
      .compactMap { tree.dom.attribute("id", of: $0) }

    #expect(ids == ["first", "added", "second", "added", "third"])
  }
}

/// A fixture file under `Tests/Fixtures`.
enum Fixture {
  static func text(_ path: String) -> String {
    let folder = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let file = folder.appending(path: "Fixtures/\(path)")
    guard let text = try? String(contentsOf: file, encoding: .utf8) else {
      preconditionFailure("No fixture at \(file.path(percentEncoded: false))")
    }
    return text
  }
}
