import Cookies
import DOM
import DisplayList
import DocumentLoader
import Fetch
import Foundation
import ScriptEngineInterface
import Testing
import Typesetting
import WebURL

@testable import SwiftEngine

/// A page's `WebSocket`s, through the app's own host for its scripts.
@MainActor
@Suite struct PageWebSocketTests {
  private let network = WebSocketOnlyNetwork()
  private let cookieStore = InMemoryCookieStore()

  private func makePage() -> SwiftPage {
    let fetcher = Fetcher(network: network, cookieStore: cookieStore)
    let page = SwiftPage(
      fetcher: DocumentFetcher(transport: FetchTransport(fetcher: fetcher)),
      textMeasurer: FixedWidthTextMeasurer())
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.visibleViewCount = 1
    return page
  }

  /// Shows a page at `address` that connects to `socket` and logs what happens to it, one
  /// word or message a line; `policy` is its Content Security Policy.
  private func load(
    _ page: SwiftPage, connectingTo socket: String, at address: String,
    policy: String = "script-src 'unsafe-inline'"
  ) async throws {
    let html = """
      <!DOCTYPE html><meta http-equiv="Content-Security-Policy" content="\(policy)"><script>
      const lines = [];
      function log(line) {
        lines.push(line);
        document.documentElement.setAttribute("data-log", lines.join("\\n"));
      }
      document.addEventListener("securitypolicyviolation", (event) =>
        log("violation " + event.effectiveDirective + " " + event.disposition));
      const socket = new WebSocket("\(socket)");
      socket.onopen = () => log("open");
      socket.onmessage = (event) => log(event.data);
      socket.onerror = () => log("error");
      socket.onclose = (event) => log("close " + event.code + event.reason + " " + event.wasClean);
      </script>
      """
    page.load(html: html, baseURL: try #require(URL(string: address)))
    try await wait { page.rendered != nil && !page.isLoading }
  }

  private func log(of page: SwiftPage?) -> String {
    guard let loaded = page?.live?.loaded else { return "" }
    let dom = loaded.tree.dom
    return dom.descendants(of: loaded.document).lazy
      .compactMap { dom.attribute("data-log", of: $0) }.first ?? ""
  }

  private func run(_ script: String, in page: SwiftPage) throws {
    let live = try #require(page.live)
    live.run {
      #expect(throws: Never.self) {
        try live.realm.runClassicScript(ScriptSource(text: script, url: "test.js"))
      }
    }
  }

  @Test func messagesGoBothWaysInOrderUntilItCloses() async throws {
    let server = try WebSocketServer()
    defer { server.stop() }
    let page = makePage()
    try await load(page, connectingTo: server.start(), at: "http://127.0.0.1:9/")
    try await wait { log(of: page) == "open" }

    try run("for (let i = 1; i < 6; i += 1) { socket.send(String(i)); }", in: page)
    try await wait { log(of: page) == "open\n1\n2\n3\n4\n5" }
    try run("socket.close(3001, 'done')", in: page)
    try await wait { log(of: page).hasSuffix("\nclose 3001done true") }
    #expect(server.closeCodes == [3001])
  }

  @Test func theServerMayCloseIt() async throws {
    let server = try WebSocketServer()
    defer { server.stop() }
    let page = makePage()
    try await load(page, connectingTo: server.start(), at: "http://127.0.0.1:9/")
    try await wait { log(of: page) == "open" }
    try run("socket.send('close')", in: page)
    try await wait { log(of: page) == "open\nclose 4000bye true" }
  }

  @Test func theHandshakeCarriesTheDocumentsOriginAndItsCookies() async throws {
    let server = try WebSocketServer()
    defer { server.stop() }
    let address = await server.start()
    let store = { (cookie: String, url: String) in
      let request = CookieRequest(
        url: try #require(WebURL(url)), sameSiteStatus: .sameSite, api: .http)
      _ = try await cookieStore.receive(setCookie: cookie, for: request)
    }
    try await store("session=mine; HttpOnly", "http://127.0.0.1/")
    try await store("session=theirs", "http://other.test/")
    let page = makePage()
    try await load(page, connectingTo: address, at: "http://127.0.0.1:9/page.html")
    try await wait { log(of: page) == "open" }

    try run("socket.send('headers')", in: page)
    try await wait { log(of: page) != "open" }
    #expect(log(of: page) == "open\ncookie: session=mine\norigin: http://127.0.0.1:9")
  }

  @Test func aConnectSourcePolicyBlocksAndReportsIt() async throws {
    let page = makePage()
    try await load(
      page, connectingTo: "ws://chat.test/", at: "http://page.test/",
      policy: "connect-src 'none'; script-src 'unsafe-inline'")
    try await wait { log(of: page).contains("close") }
    #expect(log(of: page) == "violation connect-src enforce\nerror\nclose 1006 false")
    #expect(network.openCount == 0)
  }

  @Test func anInsecureOneFromASecurePageIsMixedContent() async throws {
    let page = makePage()
    try await load(page, connectingTo: "ws://chat.test/", at: "https://page.test/")
    try await wait { log(of: page).contains("close") }
    #expect(log(of: page) == "error\nclose 1006 false")
    #expect(network.openCount == 0)
  }

  @Test func navigatingClosesAPagesConnections() async throws {
    let server = try WebSocketServer()
    defer { server.stop() }
    let page = makePage()
    try await load(page, connectingTo: server.start(), at: "http://127.0.0.1:9/")
    try await wait { log(of: page) == "open" }

    page.load(html: "<!DOCTYPE html>Next", baseURL: URL(string: "http://127.0.0.1:9/next")!)
    try await wait { server.closeCodes == [1001] }
  }

  @Test func closingTheTabClosesItsConnections() async throws {
    let server = try WebSocketServer()
    defer { server.stop() }
    var page: SwiftPage? = makePage()
    try await load(#require(page), connectingTo: server.start(), at: "http://127.0.0.1:9/")
    try await wait { log(of: page) == "open" }
    weak let closed = page

    page = nil
    try await wait { server.closeCodes == [1001] }
    #expect(closed == nil)
  }
}
