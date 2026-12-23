import DocumentParser
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing

@MainActor
@Suite struct RealmLifetimeTests {
  @Test func aDroppedRealmFreesItsBindingsAndTheirHost() throws {
    weak var freedHost: DocumentHost?
    do {
      var tree = DocumentTree()
      let document = tree.parseDocument("<p>text")
      let host = DocumentHost(
        tree: tree, document: document, selectors: FakeSelectors(),
        computedStyle: AttributeComputedStyle(), timers: ManualTimers(),
        fetcher: ManualFetcher())
      freedHost = host
      let realm = JavaScriptCoreEngine().makeWindowRealm(console: { _ in }, document: host)
      try realm.runClassicScript(ScriptSource(text: "document.body.textContent", url: "x"))
    }

    #expect(freedHost == nil)
  }
}
