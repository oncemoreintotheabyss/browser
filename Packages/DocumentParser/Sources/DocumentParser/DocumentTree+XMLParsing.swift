import DOM
import XMLSyntax

extension DocumentTree {
  /// Parses `text`, an XML document already decoded, into a new XML document in ``dom``, as
  /// the HTML Standard's XML parser does, and returns it with the error that stopped the
  /// parse, if one did. Scripts are never run.
  ///
  /// `contentType` is the document's content type: the response's MIME type, such as
  /// `application/xhtml+xml` or `image/svg+xml`. A loader decodes the bytes with XMLSyntax's
  /// `XMLDecoding`, as it decodes HTML with TextEncoding.
  ///
  /// https://html.spec.whatwg.org/multipage/xhtml.html#parsing-xhtml-documents
  @discardableResult
  public mutating func parseXMLDocument(
    _ text: String,
    contentType: String = "application/xml"
  ) -> ParsedXMLDocument {
    var scripts = IgnoredScripts()
    return parseXMLDocument(text, contentType: contentType, scripts: &scripts)
  }

  /// Parses an XML document as ``parseXMLDocument(_:contentType:)`` does, pausing after the
  /// end tag of each HTML or SVG `script` for `scripts` to run it.
  ///
  /// https://html.spec.whatwg.org/multipage/xhtml.html#parsing-xhtml-documents
  public mutating func parseXMLDocument(
    _ text: String,
    contentType: String = "application/xml",
    scripts: inout some ScriptElementHandling
  ) -> ParsedXMLDocument {
    let document = dom.createDocument(language: .xml, contentType: contentType)
    var builder = XMLTreeBuilder(text, namedCharacterReferences: HTMLCharacterReferenceTable())
    var applier = XMLTreeEventApplier(document: document)
    do throws(XMLSyntaxError) {
      while let event = try builder.nextEvent() {
        applier.apply(event, to: &self)
        if case .runScript(let id) = event {
          scripts.runScript(applier.node(id), startLine: applier.startLine(of: id), in: &self)
        }
      }
    } catch {
      return ParsedXMLDocument(document: document, error: error)
    }
    return ParsedXMLDocument(document: document, error: nil)
  }
}
