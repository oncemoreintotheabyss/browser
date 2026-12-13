import DOM
import DocumentParser

/// HTML's page load processing model for text files: a document whose body is one `pre`
/// element holding the text.
///
/// The text is decoded with a byte order mark, then the `Content-Type` `charset`, then UTF-8
/// detection for local files, then the default: the HTML encoding sniffing algorithm without
/// the prescan, since markup in a text file is text.
///
/// https://html.spec.whatwg.org/multipage/document-lifecycle.html#read-text
extension DocumentLoader {
  func textDocument(
    from response: TransportResponse,
    mimeType: MIMEType,
    isLocal: Bool
  ) -> LoadedDocument {
    var sniffer = sniffer(for: mimeType, isLocal: isLocal)
    sniffer.prescans = false
    let sniffed = sniffer.sniff(response.body)
    let text = sniffed.encoding.decode(response.body)
    var tree = DocumentTree()
    let document = tree.parsePlainTextDocument(text, contentType: mimeType.essence)
    Self.addTextDocumentStyle(to: document, in: &tree.dom)
    tree.dom.setURL(response.url.serialized, of: document)
    tree.dom.setEncodingName(sniffed.encoding.name, of: document)
    return LoadedDocument(
      tree: tree,
      document: document,
      url: response.url,
      mimeType: mimeType,
      encoding: sniffed.encoding,
      confidence: sniffed.confidence
    )
  }
}
