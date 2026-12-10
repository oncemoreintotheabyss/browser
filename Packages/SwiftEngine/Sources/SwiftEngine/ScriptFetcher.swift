import DocumentLoader
import MIMESniffing
import ScriptEngineInterface
import TextEncoding
import WebURL

/// Fetches a document's external classic scripts, all at once, off the main actor.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#fetch-a-classic-script
struct ScriptFetcher: Sendable {
  let transport: any HTTPTransport

  /// The scripts that loaded, by their `src` as written. `src` is resolved against
  /// `baseURL`; the text is decoded with the response's `charset`, else `fallbackEncoding`
  /// (the document's), a byte order mark winning over both.
  @concurrent
  func scripts(
    _ sources: [String],
    baseURL: WebURL,
    fallbackEncoding: Encoding
  ) async -> [String: ScriptSource] {
    await withTaskGroup(of: (String, ScriptSource?).self) { group in
      for source in sources {
        group.addTask {
          guard let url = WebURL(source, base: baseURL) else { return (source, nil) }
          return (source, await script(at: url, fallbackEncoding: fallbackEncoding))
        }
      }
      var scripts: [String: ScriptSource] = [:]
      for await (source, script) in group {
        scripts[source] = script
      }
      return scripts
    }
  }

  private func script(at url: WebURL, fallbackEncoding: Encoding) async -> ScriptSource? {
    // Fetching a classic script needs an ok status: an error page is not the script.
    guard let response = try? await transport.fetch(url), response.isOK else { return nil }
    let mimeType = response.contentType.flatMap { MIMEType(parsing: $0) }
    // A nosniff response must say it is JavaScript.
    if response.isNoSniff, !Self.isJavaScript(mimeType) { return nil }
    let charset = mimeType?.parameters.first { $0.name == "charset" }?.value
    let encoding = charset.flatMap { Encoding(label: $0) } ?? fallbackEncoding
    return ScriptSource(text: encoding.decode(response.body), url: response.url.serialized)
  }

  private static func isJavaScript(_ mimeType: MIMEType?) -> Bool {
    guard let mimeType else { return false }
    return ["application/javascript", "text/javascript", "application/x-javascript"]
      .contains("\(mimeType.type)/\(mimeType.subtype)")
  }
}
