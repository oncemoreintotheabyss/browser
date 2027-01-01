import DOM
import ScriptEngineInterface

/// "Fetch a classic script", from its response on.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#fetch-a-classic-script
@MainActor
enum ScriptResponse {
  /// The script of `element`'s `response`: nil for a network error, or a status that is not
  /// ok; otherwise the body, decoded by the `charset` its `Content-Type` names, or else the
  /// element's `charset` attribute, or else UTF-8.
  static func source(
    of element: NodeID, from response: ResourceResponse?, host: DocumentHost
  ) -> ScriptSource? {
    guard let response, response.type == "opaque" || (200...299).contains(response.status)
    else { return nil }
    // "Extract a MIME type" reads the header list's values combined, carrying a charset
    // from one value to the next.
    let contentTypes = response.headers.filter { $0.name.lowercased() == "content-type" }
    let combined = contentTypes.map(\.value).joined(separator: ", ")
    let mimeType = contentTypes.isEmpty ? nil : host.mimeTypes?.extract(fromContentType: combined)
    let named = host.tree.dom.attribute("charset", of: element)
    let charset = mimeType?.parameters["charset"] ?? named ?? "utf-8"
    let text =
      host.encodings?.decode(response.body, fallbackLabel: charset)
      ?? String(decoding: response.body, as: UTF8.self)
    return ScriptSource(text: text, url: response.url)
  }
}
