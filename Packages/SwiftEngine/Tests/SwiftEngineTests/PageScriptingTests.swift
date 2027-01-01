import DOM
import DocumentLoader
import ScriptEngineInterface
import Testing
import Typesetting
import WebURL

@testable import SwiftEngine

/// An engine whose realms record the scripts they run, in order, in one shared list.
@MainActor
private final class RecordingEngine: PageScriptEngine {
  final class Realm: ScriptRealm {
    let engine: RecordingEngine
    init(engine: RecordingEngine) { self.engine = engine }
    func runClassicScript(_ script: ScriptSource) throws(ScriptError) {
      engine.ran.append(script.text)
    }
  }

  var ran: [String] = []

  func makeWindowRealm(console: @escaping ConsoleSink, document: DocumentHost?) -> any ScriptRealm {
    Realm(engine: self)
  }
}

@MainActor
@Suite struct PageScriptingTests {
  private let engine = RecordingEngine()
  private let fetcher = DocumentFetcher(transport: FixtureTransport())

  private var scripting: PageScripting {
    PageScripting(
      engine: engine,
      fetcher: ScriptFetcher(
        fetcher: TransportSubresourceFetcher(transport: FixtureTransport())),
      textMeasurer: FixedWidthTextMeasurer())
  }

  @Test func runsExternalAndInlineScriptsInDocumentOrder() async throws {
    let fetched = try await fetcher.fetchedDocument(at: FixtureTransport.url("scripted.html"))
    let result = await scripting.run(fetched, environment: .testPage)

    #expect(engine.ran == ["console.log(\"external\");\n", "console.log(\"inline\")"])
    #expect(result.realm != nil)
  }

  @Test func aScriptServedWithAnErrorStatusIsNotRun() async throws {
    let fetched = try await fetcher.fetchedDocument(
      at: FixtureTransport.url("scripted-missing.html"))
    _ = await scripting.run(fetched, environment: .testPage)

    #expect(engine.ran == ["console.log(\"inline\")"])
  }

  @Test func noscriptContentIsTextOnceScriptsRun() async throws {
    let fetched = try await fetcher.fetchedDocument(at: FixtureTransport.url("scripted.html"))
    let document = await scripting.run(fetched, environment: .testPage).document
    let dom = document.tree.dom
    let paragraphs = dom.descendants(of: document.document).filter { dom.localName(of: $0) == "p" }

    #expect(paragraphs.compactMap { dom.attribute("id", of: $0) } == ["body"])
  }

  @Test func aPageWithoutScriptsIsLeftAsItWas() async throws {
    let fetched = try await fetcher.fetchedDocument(at: FixtureTransport.url("second.html"))
    let result = await scripting.run(fetched, environment: .testPage)

    #expect(result.realm == nil)
    #expect(result.document.document == fetched.document.document)
    #expect(engine.ran.isEmpty)
  }
}
