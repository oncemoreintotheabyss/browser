import ScriptEngineInterface
import Testing

/// The events of a document's loading, as the page's host has them fired.
@MainActor
@Suite struct DocumentLoadEventsTests {
  @Test func theDocumentsLoadingFiresItsEventsInOrder() throws {
    let page = DocumentPage("bindings.html")
    page.host.readiness = .loading
    try page.run("load-events.js")
    page.host.readiness = .interactive
    page.host.loadEvents?.fireDOMContentLoaded()
    page.host.finishLoading()

    #expect(
      page.messages == [
        "loading complete",
        "readystatechange at document: document interactive true false", "microtask",
        "DOMContentLoaded at document: document interactive true true", "microtask",
        "DOMContentLoaded at window: document interactive true true", "microtask",
        "readystatechange at document: document complete true false", "microtask",
        "load at window: document complete true false", "microtask",
        "pageshow true false",
      ])
  }

  @Test func aHostWithoutADocumentFiresNothing() {
    let page = DocumentPage("bindings.html")
    page.host.document = nil
    page.host.readiness = .interactive
    page.host.finishLoading()

    #expect(page.messages.isEmpty)
  }
}
