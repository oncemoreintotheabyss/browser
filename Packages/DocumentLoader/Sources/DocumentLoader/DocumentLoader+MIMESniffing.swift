import MIMESniffing

/// The MIME Sniffing Standard's algorithm for a browsing context, which decides whether a
/// response is an HTML document.
///
/// https://mimesniff.spec.whatwg.org/#sniffing-in-a-browsing-context
extension DocumentLoader {
  /// `response` with `contentType` set to the computed MIME type when its own does not say
  /// what the bytes are (missing, unparsable, or `unknown/unknown` and the like): the rules
  /// for identifying an unknown MIME type, scriptable types included unless the response said
  /// `nosniff`. Otherwise unchanged.
  static func sniffingUnknownType(of response: TransportResponse) -> TransportResponse {
    let metadata = ResourceMetadata(
      contentType: response.contentType, isNoSniff: response.isNoSniff)
    if let supplied = metadata.suppliedMIMEType, !MIMETypeSniffer.isUnknown(supplied) {
      return response
    }
    var sniffed = response
    sniffed.contentType =
      MIMETypeSniffer().computedMIMEType(of: response.body, metadata: metadata).serialized
    return sniffed
  }

  /// The response's computed MIME type, which must be HTML: the MIME type sniffing algorithm,
  /// with the supplied type extracted from `Content-Type`. A response with no `Content-Type`
  /// at all is one the caller built from bytes it knows are HTML (`response(for:)` always says
  /// what its bytes are), and is taken as `text/html`.
  static func htmlMIMEType(of response: TransportResponse) throws(LoadingError) -> MIMEType {
    let mimeType = computedMIMEType(of: response)
    guard mimeType.isHTML else { throw .unsupportedMIMEType(mimeType) }
    return mimeType
  }

  /// The response's computed MIME type when it is an XML MIME type, which HTML loads as an XML
  /// document.
  static func xmlMIMEType(of response: TransportResponse) -> MIMEType? {
    let mimeType = computedMIMEType(of: response)
    return mimeType.isXML ? mimeType : nil
  }

  /// The response's computed MIME type when it is one HTML loads as a text document: a
  /// JavaScript or JSON MIME type, `text/css`, `text/plain`, or `text/vtt`.
  ///
  /// https://html.spec.whatwg.org/multipage/document-lifecycle.html#loading-a-document
  static func textDocumentMIMEType(of response: TransportResponse) -> MIMEType? {
    let mimeType = computedMIMEType(of: response)
    let textEssences: Set<String> = ["text/css", "text/plain", "text/vtt"]
    guard mimeType.isJavaScript || mimeType.isJSON || textEssences.contains(mimeType.essence)
    else { return nil }
    return mimeType
  }

  /// The MIME type sniffing algorithm's result, with the supplied type extracted from
  /// `Content-Type`, or `text/html` when there is none.
  private static func computedMIMEType(of response: TransportResponse) -> MIMEType {
    let metadata = ResourceMetadata(
      contentType: response.contentType ?? "text/html", isNoSniff: response.isNoSniff)
    return MIMETypeSniffer().computedMIMEType(of: response.body, metadata: metadata)
  }
}
