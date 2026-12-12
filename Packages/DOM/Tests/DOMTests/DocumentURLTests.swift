import Testing

@testable import DOM

/// The document's URL and encoding, kept as strings.
///
/// https://dom.spec.whatwg.org/#concept-document-url
/// https://dom.spec.whatwg.org/#concept-document-encoding
@Suite struct DocumentURLTests {
  var tree = DOMTree()

  @Test mutating func newDocumentIsAboutBlankInUTF8() {
    let document = tree.createDocument(language: .html)
    #expect(tree.url(of: document) == "about:blank")
    #expect(tree.encodingName(of: document) == "UTF-8")
  }

  @Test mutating func setURLAndEncodingName() {
    let document = tree.createDocument(language: .xml)
    tree.setURL("https://example.com/a?b#c", of: document)
    tree.setEncodingName("windows-1252", of: document)
    #expect(tree.url(of: document) == "https://example.com/a?b#c")
    #expect(tree.encodingName(of: document) == "windows-1252")
  }

  @Test mutating func anyNodeReadsItsNodeDocument() {
    let document = tree.createDocument(language: .html)
    tree.setURL("https://example.com/", of: document)
    tree.setEncodingName("Shift_JIS", of: document)
    let text = tree.createTextNode("x", in: document)
    #expect(tree.url(of: text) == "https://example.com/")
    #expect(tree.encodingName(of: text) == "Shift_JIS")
  }

  @Test mutating func settingOnANonDocumentDoesNothing() {
    let document = tree.createDocument(language: .html)
    let text = tree.createTextNode("x", in: document)
    tree.setURL("https://example.com/", of: text)
    tree.setEncodingName("Shift_JIS", of: text)
    #expect(tree.url(of: document) == "about:blank")
    #expect(tree.encodingName(of: document) == "UTF-8")
  }

  // "clone a single node": the copy's encoding and URL are the document's.
  @Test mutating func cloneCarriesURLAndEncoding() {
    let document = tree.createDocument(language: .html)
    tree.setURL("https://example.com/", of: document)
    tree.setEncodingName("ISO-8859-2", of: document)
    let copy = tree.clone(document)
    #expect(tree.url(of: copy) == "https://example.com/")
    #expect(tree.encodingName(of: copy) == "ISO-8859-2")
  }

  // The inert template document is "a new Document", so its URL and
  // encoding are the defaults whatever its document's are.
  @Test mutating func inertTemplateDocumentHasDefaults() throws {
    let document = tree.createDocument(language: .html)
    tree.setURL("https://example.com/", of: document)
    tree.setEncodingName("ISO-8859-2", of: document)
    let template = try tree.createElement("template", in: document)
    let contents = try #require(tree.templateContents(of: template))
    #expect(tree.url(of: contents) == "about:blank")
    #expect(tree.encodingName(of: contents) == "UTF-8")
  }
}
