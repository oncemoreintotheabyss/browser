import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing

/// A realm and everything its console printed.
@MainActor
private final class Page {
  var messages: [ConsoleMessage] = []
  private(set) var realm: (any ScriptRealm)!

  init(engine: JavaScriptCoreEngine = JavaScriptCoreEngine()) {
    realm = engine.makeWindowRealm { [unowned self] in self.messages.append($0) }
  }

  func run(_ fixture: String, startLine: Int = 1) throws(ScriptError) {
    try realm.runClassicScript(Fixture.script(fixture, startLine: startLine))
  }
}

@MainActor
@Suite struct JavaScriptCoreRealmTests {
  @Test func consoleMethodsPrintAtTheirLevels() throws {
    let page = Page()
    try page.run("console.js")

    #expect(
      page.messages == [
        ConsoleMessage(level: .log, text: "hello 42 true"),
        ConsoleMessage(level: .warn, text: "careful"),
        ConsoleMessage(level: .error, text: "broken"),
        ConsoleMessage(level: .error, text: "Assertion failed: shown"),
        ConsoleMessage(level: .log, text: "ignored names exist"),
      ]
    )
  }

  @Test func windowAndSelfAreTheGlobalObject() throws {
    let page = Page()
    try page.run("window.js")

    #expect(page.messages.map(\.text) == ["true true object", "true"])
  }

  @Test func anUncaughtExceptionComesBackWithWhereItWasThrown() {
    let page = Page()

    #expect(
      throws: ScriptError(
        message: "ReferenceError: Can't find variable: undefinedFunction",
        url: "https://example.org/throws.js",
        line: 13,
        // JavaScriptCore points at the call's parenthesis.
        column: 18
      )
    ) {
      try page.run("throws.js", startLine: 11)
    }
  }

  @Test func scriptsShareTheirRealmsGlobalsAndStopAtTheirException() throws {
    let page = Page()
    _ = try? page.run("throws.js")
    try page.run("remembers.js")

    #expect(page.messages.map(\.text) == ["string undefined"])
  }

  @Test func realmsOfOneEngineDoNotShareGlobals() throws {
    let engine = JavaScriptCoreEngine()
    let first = Page(engine: engine)
    let second = Page(engine: engine)
    _ = try? first.run("throws.js")
    try second.run("remembers.js")

    #expect(second.messages.map(\.text) == ["undefined undefined"])
  }
}

/// A script under `Tests/Fixtures/Scripts`, known by a URL on example.org.
enum Fixture {
  static func script(_ name: String, startLine: Int) -> ScriptSource {
    let folder = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let file = folder.appending(path: "Fixtures/Scripts/\(name)")
    guard let text = try? String(contentsOf: file, encoding: .utf8) else {
      preconditionFailure("No fixture at \(file.path(percentEncoded: false))")
    }
    return ScriptSource(text: text, url: "https://example.org/\(name)", startLine: startLine)
  }

  /// The text of a page under `Tests/Fixtures/Pages`.
  static func page(_ name: String) -> String {
    let folder = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let file = folder.appending(path: "Fixtures/Pages/\(name)")
    guard let text = try? String(contentsOf: file, encoding: .utf8) else {
      preconditionFailure("No fixture at \(file.path(percentEncoded: false))")
    }
    return text
  }
}
