import DOM
import DisplayList
import DocumentLoader
import Fetch
import ScriptEngineInterface
import Testing
import Typesetting
import WebURL

@testable import SwiftEngine

/// An engine whose realm records the scripts it runs.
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

/// The document's Content Security Policy decides which of its inline scripts run and which
/// of its `style` elements and `style` attributes apply: `pages/inline-policies.html`, under a
/// policy that allows only what carries the nonce `abc`.
@MainActor
@Suite struct InlinePolicyTests {
  static let headers: HeaderList = [
    ("Content-Security-Policy", "script-src 'nonce-abc'; style-src 'nonce-abc'")
  ]

  @Test func onlyTheNoncedInlineScriptRuns() async throws {
    let engine = RecordingEngine()
    let scripting = PageScripting(
      engine: engine,
      fetcher: ScriptFetcher(fetcher: TransportSubresourceFetcher(transport: FixtureTransport())),
      textMeasurer: FixedWidthTextMeasurer())
    var fetched = try await DocumentFetcher(transport: FixtureTransport())
      .fetchedDocument(at: FixtureTransport.url("inline-policies.html"))
    fetched.headers = Self.headers

    _ = await scripting.run(fetched, environment: .testPage)

    #expect(engine.ran == ["console.log(\"nonced\")"])
  }

  @Test func withoutAPolicyEveryInlineScriptRuns() async throws {
    let engine = RecordingEngine()
    let scripting = PageScripting(
      engine: engine,
      fetcher: ScriptFetcher(fetcher: TransportSubresourceFetcher(transport: FixtureTransport())),
      textMeasurer: FixedWidthTextMeasurer())
    let fetched = try await DocumentFetcher(transport: FixtureTransport())
      .fetchedDocument(at: FixtureTransport.url("inline-policies.html"))

    _ = await scripting.run(fetched, environment: .testPage)

    #expect(engine.ran == ["console.log(\"nonced\")", "console.log(\"plain\")"])
  }

  @Test func onlyTheNoncedStyleElementAppliesAndNoStyleAttribute() async throws {
    let reds = try await Self.reds(headers: Self.headers)

    #expect(reds == ["nonced": 1, "plain": 0, "attributed": 0])
  }

  @Test func withoutAPolicyEveryInlineStyleApplies() async throws {
    let reds = try await Self.reds(headers: [])

    #expect(reds == ["nonced": 1, "plain": 2, "attributed": 3])
  }

  /// The red channel of each paragraph's color, by its `id`.
  private static func reds(headers: HeaderList) async throws -> [String: Int] {
    let document = try await FixtureTransport.document("inline-policies.html")
    let client = RequestClient.document(at: document.url, headers: headers)
    let preparation = PagePreparation(
      textMeasurer: FixedWidthTextMeasurer(),
      subresources: TransportSubresourceFetcher(transport: FixtureTransport()))
    let prepared = await preparation.prepareFully(document, client: client)
    let page = await preparation.render(
      prepared, for: Viewport(size: Size(width: 800, height: 600), scale: 1))
    let dom = document.tree.dom
    var reds: [String: Int] = [:]
    for element in dom.descendants(of: document.document) where dom.localName(of: element) == "p" {
      guard let id = dom.attribute("id", of: element),
        let style = page.styledDocument.style(of: element)
      else { continue }
      reds[id] = Int((style.color.red * 255).rounded())
    }
    return reds
  }
}
