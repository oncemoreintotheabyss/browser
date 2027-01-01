import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing

/// A fixture page in a realm with a document, and everything its console printed.
@MainActor
final class DocumentPage {
  var messages: [String] = []
  let host: DocumentHost
  private(set) var realm: (any ScriptRealm)!

  init(
    _ page: String, timers: (any TimerScheduling)? = nil,
    headerRules: (any FetchHeaderRules)? = nil, urls: (any URLParsing)? = nil,
    urlPatterns: (any URLPatternCompiling)? = nil, fetcher: (any ResourceFetching)? = nil,
    forms: (any FormEntryEncoding)? = nil,
    mimeTypes: (any MIMETypeParsing)? = nil, encodings: (any TextEncodings)? = PageEncodings(),
    base64: (any Base64Encoding)? = nil, cookieStore: (any CookieStoreAccess)? = nil,
    documentCookies: (any DocumentCookieAccess)? = nil,
    styleDeclarations: (any StyleDeclarationParsing)? = nil,
    frames: (any FrameLoading)? = nil, url: String = "about:blank",
    scripts: (any ScriptElementLoading)? = nil, images: (any ImageDecoding)? = nil,
    baseURLs: (any DocumentBaseURLs)? = nil,
    trustedTypes: (any TrustedTypesEnforcement)? = nil,
    policyDelivery: (any ContentSecurityPolicyDelivery)? = nil,
    eventHandlerAttributes: (any EventHandlerAttributeChecking)? = nil,
    inlineStyles: (any InlineStyleChecking)? = nil,
    sanitizing: (any HTMLSanitizing)? = nil,
    webSockets: (any WebSocketConnecting)? = nil,
    windowGeometry: (any WindowGeometryReading)? = nil
  ) {
    var tree = DocumentTree()
    let document = tree.parseDocument(Fixture.page(page))
    tree.dom.setURL(url, of: document)
    host = DocumentHost(
      tree: tree, document: document, selectors: FakeSelectors(),
      computedStyle: AttributeComputedStyle(), timers: timers, headerRules: headerRules,
      urls: urls, urlPatterns: urlPatterns, fetcher: fetcher, forms: forms, mimeTypes: mimeTypes,
      encodings: encodings, base64: base64, cookieStore: cookieStore,
      documentCookies: documentCookies, styleDeclarations: styleDeclarations, frames: frames,
      scripts: scripts, images: images, baseURLs: baseURLs, trustedTypes: trustedTypes,
      policyDelivery: policyDelivery, eventHandlerAttributes: eventHandlerAttributes,
      inlineStyles: inlineStyles, sanitizing: sanitizing, webSockets: webSockets,
      windowGeometry: windowGeometry)
    realm = JavaScriptCoreEngine().makeWindowRealm(
      console: { [unowned self] in self.messages.append($0.text) }, document: host)
  }

  func run(_ fixture: String) throws(ScriptError) {
    try realm.runClassicScript(Fixture.script(fixture, startLine: 1))
  }
}

@MainActor
@Suite struct DOMBindingsTests {
  @Test func scriptsWalkTheTreeThroughNodesAndElements() throws {
    let page = DocumentPage("bindings.html")
    try page.run("tree.js")

    #expect(
      page.messages == [
        "#document 9 HTML",
        "DIV div outer box first true",
        "P 8 2 1",
        "true true true true",
        "true One two true",
      ]
    )
  }

  @Test func scriptsReadAndChangeAttributes() throws {
    let page = DocumentPage("bindings.html")
    try page.run("attributes.js")

    #expect(
      page.messages == [
        "red null true",
        "set false true id,class,data-background-color,title",
        "InvalidCharacterError true",
      ]
    )
  }

  @Test func selectorsAreParsedByThePageAndMatchedInTheTree() throws {
    let page = DocumentPage("bindings.html")
    try page.run("selectors.js")

    #expect(page.messages == ["2 a null", "true false outer null", "3", "SyntaxError"])
  }

  @Test func markupIsSerializedAndParsed() throws {
    let page = DocumentPage("bindings.html")
    try page.run("markup.js")

    #expect(page.messages == ["One <b>two</b>", "<p id=\"named\">One <b>two</b></p>", "I new"])
  }

  @Test func scriptsChangeThePagesTree() throws {
    let page = DocumentPage("bindings.html")
    try page.run("mutation.js")

    #expect(page.messages == ["true 4 d", "3 b", "3 t", "HierarchyRequestError"])
    let document = try #require(page.host.document)
    let items = page.host.tree.dom.elements(withTagName: "li", in: document)
    #expect(items.map { page.host.tree.dom.textContent(of: $0) } == ["b", "c", "d"])
  }

  @Test func elementsWithAnIDAreGlobalsThatScriptsCanReplace() throws {
    let page = DocumentPage("bindings.html")
    try page.run("named.js")

    #expect(page.messages == ["named object undefined", "replaced"])
  }

  @Test func computedStyleComesFromThePage() throws {
    let page = DocumentPage("bindings.html")
    try page.run("style.js")

    #expect(page.messages == ["red lime \"\""])
  }

  @Test func eventsAreDispatchedThroughTheTreeAndTheWindow() throws {
    let page = DocumentPage("bindings.html")
    try page.run("events.js")

    #expect(
      page.messages == [
        "window capture:1:false, outer capture:1:false, target:2:true, once:2:true, "
          + "outer bubble:3:false, document bubble:3:false true",
        // An event that does not bubble still goes through the capture phase.
        "window capture:1:false, outer capture:1:false, target:2:true",
        "stopped false",
        "handled custom x",
        "true number",
        "initEvent after true true false",
      ]
    )
  }

  @Test func aTopLevelWindowIsItsOwnParentAndTop() throws {
    let page = DocumentPage("bindings.html")
    try page.run("window-relations.js")

    #expect(page.messages == ["true true null"])
  }

  @Test func aRealmWithoutADocumentHasANullDocument() throws {
    var messages: [String] = []
    let realm = JavaScriptCoreEngine().makeWindowRealm { messages.append($0.text) }
    try realm.runClassicScript(Fixture.script("no-document.js", startLine: 1))

    #expect(messages == ["null"])
  }
}
