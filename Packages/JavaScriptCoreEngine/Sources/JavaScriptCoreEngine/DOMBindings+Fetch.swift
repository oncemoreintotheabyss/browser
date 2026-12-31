import DOM
import JavaScriptCore
import ScriptEngineInterface

/// Native functions behind `fetch()` and `XMLHttpRequest`: the binding scripts make the
/// request, and the page's ``ResourceFetching`` fetches it. A header list crosses as one flat
/// array of strings, name then value; a body as a byte string, one code point per byte, as
/// header values do.
///
/// https://fetch.spec.whatwg.org/#fetch-method
extension DOMBindings {
  func installFetchFunctions() {
    define("hasFetcher") { [unowned self] _ in .boolean(self.host.fetcher != nil) }
    // `blocksAsMixedContent(url)`: whether the page blocks a request to `url` before it goes out.
    define("blocksAsMixedContent") { [unowned self] arguments in
      .boolean(self.host.fetcher?.blocksAsMixedContent(arguments.string(0)) ?? false)
    }
    installStreamedFetchFunctions()
    // `fetchSynchronously(fields, headers, body)`: `fields` is the method, URL, mode, credentials,
    // cache, redirect, referrer, referrer policy, integrity, and optionally "true" for the
    // use-CORS-preflight and use-URL-credentials flags and "safe" for an unset
    // unsafe-request flag, then for a `blob:` URL that names a
    // blob, its type and bytes. Returns the type, status, status text, headers, body, and
    // URL list, or an empty array for a network error, once the page has answered.
    define("fetchSynchronously") { [unowned self] arguments in
      guard let fetcher = self.host.fetcher,
        let response = fetcher.fetchSynchronously(self.request(arguments))
      else { return .object(NSArray()) }
      return .object(Self.answerArguments(response) as NSArray)
    }
  }

  /// The request `fetchSynchronously(fields, headers, body)` describes, from the origin of the
  /// realm's document.
  func request(_ arguments: NativeArguments) -> ResourceRequest {
    let fields = arguments.strings(0)
    let field = { (index: Int) in index < fields.count ? fields[index] : "" }
    let flat = arguments.strings(1)
    let headers = stride(from: 0, to: flat.count - 1, by: 2).map {
      HeaderEntry(name: flat[$0], value: flat[$0 + 1])
    }
    let body = arguments.optionalString(2).map(ByteString.bytes(of:))
    return ResourceRequest(
      method: field(0), url: field(1), headers: headers, body: body, mode: field(2),
      credentials: field(3), cache: field(4), redirect: field(5), referrer: field(6),
      referrerPolicy: field(7), integrity: field(8), usesCORSPreflight: field(9) == "true",
      isUnsafeRequest: field(11) != "safe", usesURLCredentials: field(10) == "true",
      blobURLEntry: fields.count > 13
        ? ResourceBlob(bytes: ByteString.bytes(of: fields[13]), type: fields[12]) : nil,
      origin: host.document.map { host.tree.dom.origin(of: $0) }, client: host.resourceClient)
  }

  private static func answerArguments(_ response: ResourceResponse) -> [Any] {
    [
      response.type, response.status, response.statusText,
      response.headers.flatMap { [$0.name, $0.value] }, ByteString.string(of: response.body),
      response.urlList,
    ]
  }
}
