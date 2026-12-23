import DOM
import JavaScriptCore
import ScriptEngineInterface

/// Native functions behind `fetch()`: `Bindings/Fetch.js` makes the request, the page's
/// ``ResourceFetching`` fetches it, and the answer goes back to the script's callback. A
/// header list crosses as one flat array of strings, name then value; a body as a byte
/// string, one code point per byte, as header values do.
///
/// https://fetch.spec.whatwg.org/#fetch-method
extension DOMBindings {
  func installFetchFunctions() {
    define("hasFetcher") { [unowned self] _ in .boolean(self.host.fetcher != nil) }
    // `blocksAsMixedContent(url)`: whether the page blocks a request to `url` before it goes out.
    define("blocksAsMixedContent") { [unowned self] arguments in
      .boolean(self.host.fetcher?.blocksAsMixedContent(arguments.string(0)) ?? false)
    }
    // `fetch(fields, headers, body, answer)`: `fields` is the method, URL, mode, credentials,
    // cache, redirect, referrer, referrer policy, integrity, and optionally "true" for the
    // use-CORS-preflight and use-URL-credentials flags, then for a `blob:` URL that names a
    // blob, its type and bytes. `answer` gets the type,
    // status, status text, headers, body, and URL list, or nothing for a network error.
    define("fetch") { [unowned self] arguments in
      guard let fetcher = self.host.fetcher, arguments.values.count > 3 else { return .nothing }
      let answer = arguments.values[3]
      fetcher.fetch(self.request(arguments)) { [weak self] response in
        self?.callFromHost(answer, withArguments: response.map(Self.answerArguments) ?? [])
      }
      return .nothing
    }
    installStreamedFetchFunctions()
    // `fetchSynchronously(fields, headers, body)`: the answer's fields as `fetch()`'s
    // `answer` gets them, returned before the call returns; empty for a network error.
    define("fetchSynchronously") { [unowned self] arguments in
      guard let fetcher = self.host.fetcher,
        let response = fetcher.fetchSynchronously(self.request(arguments))
      else { return .object(NSArray()) }
      return .object(Self.answerArguments(response) as NSArray)
    }
  }

  /// The request `fetch(fields, headers, body, answer)` describes, from the origin of the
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
      usesURLCredentials: field(10) == "true",
      blobURLEntry: fields.count > 12
        ? ResourceBlob(bytes: ByteString.bytes(of: fields[12]), type: fields[11]) : nil,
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
