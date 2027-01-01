import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Selectors that never parse: these tests do not match anything.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

@MainActor
@Suite struct DocumentHostTests {
  private func makeHost() -> DocumentHost {
    DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
  }

  @Test func aLentTreeIsTheHostsWhileTheBodyRuns() {
    let host = makeHost()
    var tree = DocumentTree()
    let document = tree.parseDocument("<p id=lent>")

    let found = host.lending(&tree) { host.tree.dom.element(withID: "lent", in: document) }

    #expect(found != nil)
  }

  @Test func aLentTreeComesBackWithWhatTheBodyChanged() {
    let host = makeHost()
    var tree = DocumentTree()
    let document = tree.parseDocument("<p id=lent>")

    host.lending(&tree) {
      guard let paragraph = host.tree.dom.element(withID: "lent", in: document) else { return }
      try? host.tree.dom.setAttribute("id", "changed", on: paragraph)
    }

    #expect(tree.dom.element(withID: "changed", in: document) != nil)
  }

  @Test func theHostHoldsNoTreeOnceItIsReturned() {
    let host = makeHost()
    var tree = DocumentTree()
    let document = tree.parseDocument("<p id=lent>")

    host.lending(&tree) {}

    #expect(host.tree.dom.isValid(document) == false)
  }

  @Test func headerRulesThatReadNoLengthsKnowNone() {
    let headers = [HeaderEntry(name: "Content-Length", value: "5")]
    #expect(NoHeaderRules().extractedLength(from: headers) == nil)
  }

  @Test func aHostHasHeaderRulesOnlyWhenThePageGivesThem() {
    let without = makeHost()
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(), headerRules: NoHeaderRules())

    #expect(without.headerRules == nil)
    #expect(with.headerRules != nil)
  }

  @Test func aHostHasAURLParserOnlyWhenThePageGivesOne() {
    let without = makeHost()
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(), urls: NoURLs())

    #expect(without.urls == nil)
    #expect(with.urls?.parse("https://example.org/", base: nil) == nil)
  }

  @Test func aHostHasURLPatternsOnlyWhenThePageGivesThem() throws {
    let without = makeHost()
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(), urlPatterns: NoURLPatterns())

    #expect(without.urlPatterns == nil)
    #expect(throws: URLPatternFailure(message: "no patterns")) {
      try with.urlPatterns?.compile(.string("/a"), baseURL: nil, ignoreCase: false)
    }
  }

  @Test func aHostHasFormEncodingsOnlyWhenThePageGivesThem() {
    let without = makeHost()
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(), forms: NoForms())

    #expect(without.forms == nil)
    #expect(with.forms?.parseURLEncoded(Array("a=b".utf8)) == [])
  }

  @Test func aHostHasAMIMETypeParserOnlyWhenThePageGivesOne() {
    let without = makeHost()
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(), mimeTypes: NoMIMETypes())

    #expect(without.mimeTypes == nil)
    #expect(with.mimeTypes?.extract(fromContentType: "text/plain") == nil)
    #expect(with.mimeTypes?.charsetRewrittenToUTF8(inContentType: "text/plain;charset=a") == nil)
  }

  @Test func aHostHasTextEncodingsOnlyWhenThePageGivesThem() {
    let without = makeHost()
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(), encodings: NoEncodings())

    #expect(without.encodings == nil)
    #expect(with.encodings?.makeDecoder(label: "utf-8", fatal: false, ignoreBOM: false) == nil)
    #expect(with.encodings?.decode([0x61], fallbackLabel: "utf-8") == "")
    #expect(with.encodings?.utf8Encode("a") == [])
  }

  @Test func aHostHasBase64OnlyWhenThePageGivesIt() {
    let without = makeHost()
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(), base64: NoBase64())

    #expect(without.base64 == nil)
    #expect(with.base64?.forgivingBase64Decode("YQ==") == nil)
    #expect(with.base64?.forgivingBase64Encode([0x61]) == "")
  }

  @Test func aHostHasStyleDeclarationsOnlyWhenThePageGivesThem() {
    let without = makeHost()
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      styleDeclarations: NoStyleDeclarations())

    #expect(without.styleDeclarations == nil)
    #expect(with.styleDeclarations?.declarations(in: "color: red") == [])
    #expect(with.styleDeclarations?.declarations(setting: "color", to: "red") == nil)
    #expect(with.styleDeclarations?.supports(condition: "(color: red)") == false)
  }

  @Test func aHostsDocumentHasNoReferrerUntilThePageGivesIt() {
    let host = makeHost()
    #expect(host.referrer == "")
    host.referrer = "https://example.org/from.html"
    #expect(host.referrer == "https://example.org/from.html")
  }

  @Test func aResponseCarriesTheReferrerItsRequestWentOutWith() {
    let plain = ResourceResponse(status: 200, urlList: ["https://example.org/"])
    let navigated = ResourceResponse(
      status: 200, urlList: ["https://example.org/"], requestReferrer: "https://example.org/a")

    #expect(plain.requestReferrer == nil)
    #expect(navigated.requestReferrer == "https://example.org/a")
  }

  @Test func aHostWithoutADocumentIsNoRequestsClient() {
    #expect(makeHost().resourceClient == nil)
  }

  @Test func aHostsDocumentIsItsRequestsClientWithItsReferrerPolicy() {
    var tree = DocumentTree()
    let document = tree.parseDocument("")
    tree.dom.setURL("https://example.org/frame.html", of: document)
    let host = DocumentHost(
      tree: tree, document: document, selectors: NoSelectors(), computedStyle: NoComputedStyle())
    host.referrerPolicy = "origin"

    #expect(
      host.resourceClient
        == ResourceClient(url: "https://example.org/frame.html", referrerPolicy: "origin"))
  }

  @Test func aSrcdocDocumentsReferrerComesFromItsAboutBaseURL() {
    var tree = DocumentTree()
    let document = tree.parseDocument("")
    tree.dom.setURL("about:srcdoc", of: document)
    tree.dom.setAboutBaseURL("https://example.org/page.html", of: document)
    let host = DocumentHost(
      tree: tree, document: document, selectors: NoSelectors(), computedStyle: NoComputedStyle())

    #expect(host.resourceClient?.srcdocAncestorURL == "https://example.org/page.html")
  }

  @Test func aHostsClientNamesItsAncestorsOrigins() {
    var tree = DocumentTree()
    let document = tree.parseDocument("")
    let host = DocumentHost(
      tree: tree, document: document, selectors: NoSelectors(), computedStyle: NoComputedStyle())
    #expect(host.resourceClient?.ancestorOrigins == [])

    let ancestors: [DocumentOrigin] = [.opaque(OpaqueOriginID()), .tuple("https://example.org")]
    host.ancestorOrigins = ancestors

    #expect(host.resourceClient?.ancestorOrigins == ancestors)
  }
}

/// Style declarations that support no property: these tests only carry them.
private struct NoStyleDeclarations: StyleDeclarationParsing {
  func declarations(in text: String) -> [StyleDeclaration] { [] }
  func declarations(setting property: String, to value: String) -> [StyleDeclaration]? { nil }
  func longhands(of property: String) -> [String] { [] }
  func value(of property: String, in declarations: [StyleDeclaration]) -> String { "" }
  func serialize(_ declarations: [StyleDeclaration]) -> String { "" }
  func supports(property: String, value: String) -> Bool { false }
  func supports(condition: String) -> Bool { false }
}

/// Base64 that decodes nothing: these tests only carry it.
private struct NoBase64: Base64Encoding {
  func forgivingBase64Decode(_ data: String) -> [UInt8]? { nil }
  func forgivingBase64Encode(_ data: [UInt8]) -> String { "" }
}

/// Text encodings that know no encoding: these tests only carry them.
private struct NoEncodings: TextEncodings {
  func makeDecoder(label: String, fatal: Bool, ignoreBOM: Bool) -> (any TextDecoding)? { nil }
  func decode(_ bytes: [UInt8], fallbackLabel: String) -> String { "" }
  func utf8Encode(_ input: String) -> [UInt8] { [] }
}

/// Form encodings that make nothing: these tests only carry them.
private struct NoForms: FormEntryEncoding {
  func parseURLEncoded(_ input: [UInt8]) -> [NameValuePair] { [] }
  func serializeURLEncoded(_ pairs: [NameValuePair]) -> String { "" }
  func encodeMultipart(_ entries: [FormDataEntry]) -> MultipartBody {
    MultipartBody(boundary: "", bytes: [])
  }
  func encodeSubmission(
    of entries: [FormDataEntry], as encodingType: FormEncodingType
  ) -> POSTResource {
    POSTResource(body: [], contentType: "")
  }
}

/// A MIME type parser that fails on everything: these tests only carry it.
private struct NoMIMETypes: MIMETypeParsing {
  func extract(fromContentType value: String) -> ParsedMIMEType? { nil }
  func charsetRewrittenToUTF8(inContentType value: String) -> String? { nil }
}

/// URL patterns that compile nothing: these tests only carry them.
private struct NoURLPatterns: URLPatternCompiling {
  func compile(
    _ input: URLPatternInput, baseURL: String?, ignoreCase: Bool
  ) throws(URLPatternFailure) -> any CompiledURLPattern {
    throw URLPatternFailure(message: "no patterns")
  }
}

/// A URL parser that fails on everything: these tests only carry it.
private struct NoURLs: URLParsing {
  func parse(_ input: String, base: String?) -> ParsedURL? { nil }
  func setting(_ attribute: URLAttribute, to value: String, on href: String) -> ParsedURL? {
    nil
  }
}

/// Header rules that accept nothing: these tests only carry them.
private struct NoHeaderRules: FetchHeaderRules {
  func isName(_ name: String) -> Bool { false }
  func isValue(_ value: String) -> Bool { false }
  func normalize(_ value: String) -> String { value }
  func isForbiddenRequestHeader(_ header: HeaderEntry) -> Bool { true }
  func isForbiddenResponseHeaderName(_ name: String) -> Bool { true }
  func isNoCORSSafelistedRequestHeader(_ header: HeaderEntry) -> Bool { false }
  func isNoCORSSafelistedRequestHeaderName(_ name: String) -> Bool { false }
  func isPrivilegedNoCORSRequestHeaderName(_ name: String) -> Bool { false }
  func combinedValue(of name: String, in headers: [HeaderEntry]) -> String? { nil }
  func sortedAndCombined(_ headers: [HeaderEntry]) -> [HeaderEntry] { [] }
}
