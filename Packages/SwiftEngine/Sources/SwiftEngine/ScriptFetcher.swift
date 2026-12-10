import Fetch
import MIMESniffing
import ScriptEngineInterface
import TextEncoding
import WebURL

/// Fetches a document's external classic scripts, all at once, off the main actor, through
/// Fetch as script requests that carry the document's client.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#fetch-a-classic-script
struct ScriptFetcher: Sendable {
  let fetcher: any SubresourceFetching

  /// The scripts that loaded, by their `src` as written. `src` is resolved against
  /// `baseURL`; the text is decoded with the response's `charset`, else `fallbackEncoding`
  /// (the document's), a byte order mark winning over both. Every request carries `client`.
  @concurrent
  func scripts(
    _ sources: [String],
    baseURL: WebURL,
    fallbackEncoding: Encoding,
    client: RequestClient? = nil
  ) async -> [String: ScriptSource] {
    await withTaskGroup(of: (String, ScriptSource?).self) { group in
      for source in sources {
        group.addTask {
          guard let url = WebURL(source, base: baseURL) else { return (source, nil) }
          var request = Request.script(at: url, for: baseURL)
          request.client = client
          return (source, await script(for: request, fallbackEncoding: fallbackEncoding))
        }
      }
      var scripts: [String: ScriptSource] = [:]
      for await (source, script) in group {
        scripts[source] = script
      }
      return scripts
    }
  }

  private func script(for request: Request, fallbackEncoding: Encoding) async -> ScriptSource? {
    let response = await fetcher.fetch(request)
    // A cross-origin script's response is opaque to scripts, but the user agent runs it.
    let readable = response.internalResponse ?? response
    // Fetching a classic script needs an ok status: an error page is not the script.
    guard !response.isNetworkError, Status.isOK(readable.status),
      let body = try? await readable.body?.allBytes() ?? []
    else { return nil }
    let mimeType = readable.mimeType
    // A nosniff response must say it is JavaScript.
    if readable.isNoSniff, !Self.isJavaScript(mimeType) { return nil }
    let encoding = mimeType?["charset"].flatMap { Encoding(label: $0) } ?? fallbackEncoding
    let url = readable.url ?? request.url
    return ScriptSource(text: encoding.decode(body), url: url.serialized)
  }

  private static func isJavaScript(_ mimeType: MIMEType?) -> Bool {
    guard let mimeType else { return false }
    return ["application/javascript", "text/javascript", "application/x-javascript"]
      .contains(mimeType.essence)
  }
}
