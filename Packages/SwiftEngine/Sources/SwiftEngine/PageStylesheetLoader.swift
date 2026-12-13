import CSSParser
import DOM
import DocumentLoader
import Fetch
import Style
import TextEncoding
import WebURL

/// Fetches the stylesheets a document links to and imports, for Style:
/// each URL resolved against the document's base URL (or the importing
/// stylesheet's URL), fetched as a stylesheet request, and decoded as CSS
/// Syntax says, with the document's encoding as the fallback.
///
/// https://html.spec.whatwg.org/multipage/links.html#link-type-stylesheet
struct PageStylesheetLoader: StylesheetLoading {
  let fetcher: any SubresourceFetching
  /// What fetches the imports of fetched stylesheets, which are found only by reading them.
  let importFetcher: any SubresourceFetching
  let documentURL: WebURL
  let baseURL: WebURL
  let documentEncoding: Encoding
  let isQuirksMode: Bool
  /// The document's client, which every stylesheet request carries.
  let client: RequestClient?

  init(
    document: LoadedDocument, fetcher: any SubresourceFetching,
    importFetcher: (any SubresourceFetching)? = nil, client: RequestClient? = nil
  ) {
    self.fetcher = fetcher
    self.importFetcher = importFetcher ?? fetcher
    self.client = client
    documentURL = document.url
    baseURL =
      LinkResolver(
        tree: document.tree.dom, document: document.document, documentURL: document.url,
        cspList: client?.cspList
      ).baseURL
    documentEncoding = document.encoding
    isQuirksMode = document.tree.dom.mode(of: document.document) == .quirks
  }

  func loadStylesheet(url: String, baseURL importer: String?) async -> FetchedStylesheet? {
    let referrer = importer.flatMap { WebURL($0) } ?? documentURL
    guard let resolved = WebURL(url, base: importer.flatMap { WebURL($0) } ?? baseURL) else {
      return nil
    }
    var request = Request.stylesheet(at: resolved, for: referrer)
    request.client = client
    // Style asks with no base URL for what the document names (its links and its `style`
    // elements' imports), and with the importing stylesheet's URL for that stylesheet's imports.
    let response = await (importer == nil ? fetcher : importFetcher).fetch(request)
    // A cross-origin stylesheet's response is opaque to scripts, but the
    // user agent reads it all the same.
    let readable = response.internalResponse ?? response
    guard !response.isNetworkError, Status.isOK(readable.status), isCSS(readable, from: resolved),
      let body = try? await readable.body?.allBytes() ?? []
    else { return nil }
    let text = CSSStylesheetDecoding.decode(
      body,
      protocolEncodingLabel: readable.mimeType?["charset"],
      environmentEncoding: documentEncoding
    )
    return FetchedStylesheet(url: (readable.url ?? resolved).serialized, text: text)
  }

  /// A stylesheet must be served as `text/css`, except that a document in
  /// quirks mode takes any type from its own origin.
  ///
  /// https://html.spec.whatwg.org/multipage/semantics.html#link-type-stylesheet
  private func isCSS(_ response: Response, from url: WebURL) -> Bool {
    if response.mimeType?.essence == "text/css" { return true }
    guard isQuirksMode, case .tuple(let scheme, let host, let port) = documentURL.origin,
      case .tuple(scheme, host, port) = (response.url ?? url).origin
    else { return false }
    return true
  }
}
