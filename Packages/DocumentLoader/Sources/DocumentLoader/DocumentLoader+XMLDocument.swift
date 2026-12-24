import DOM
import DocumentParser
import TextEncoding
import XMLDecoding
import XMLSyntax

/// HTML's page load processing model for XML files: the bytes are decoded as XML says (a byte
/// order mark, then the `Content-Type` `charset`, then the XML declaration, then UTF-8) and
/// parsed by the XML parser into an XML document.
///
/// Bytes that cannot be decoded give an empty document and the error, as a parse that stops
/// at a well-formedness error keeps what it built and the error; reporting it is the caller's.
///
/// https://html.spec.whatwg.org/multipage/document-lifecycle.html#read-xml
extension DocumentLoader {
  func xmlDocument(from response: TransportResponse, mimeType: MIMEType) -> LoadedDocument {
    let transportEncoding = mimeType["charset"].flatMap { Encoding(label: $0) }
    let decoder = XMLDocumentDecoder(bytes: response.body, transportEncoding: transportEncoding)
    let encoding = (try? decoder.encoding()) ?? .utf8
    var tree = DocumentTree()
    let parsed: ParsedXMLDocument
    var error: XMLSyntaxError?
    switch decoder.decoded {
    case .success(let text):
      parsed = tree.parseXMLDocument(text, contentType: mimeType.essence)
      error = parsed.error
    case .failure(let decodingError):
      parsed = tree.parseXMLDocument("", contentType: mimeType.essence)
      error = decodingError
    }
    tree.dom.setURL(response.url.serialized, of: parsed.document)
    tree.dom.setOrigin(DocumentOrigin(response.url.origin), of: parsed.document)
    tree.dom.setEncodingName(encoding.name, of: parsed.document)
    var loaded = LoadedDocument(
      tree: tree, document: parsed.document, url: response.url, mimeType: mimeType,
      encoding: encoding, confidence: .certain)
    loaded.xmlError = error
    return loaded
  }
}
