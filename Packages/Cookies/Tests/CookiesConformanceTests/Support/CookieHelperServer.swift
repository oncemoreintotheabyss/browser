import Cookies
import Foundation
import ScriptEngineInterface
import WebURL

/// web-platform-tests' `cookiestore/resources/cookie_helper.py`, answered against the page's
/// own store as a network round trip would carry the cookies: a GET echoes the request's
/// `Cookie` header in the body as `cookie=` and its bytes percent-encoded, and a POST sends
/// each `set-cookie` parameter of its query and form body as a `Set-Cookie` header, echoing
/// them as `set-cookie=` lines. The body is `text/plain` in the `charset` parameter's
/// encoding (UTF-8 unless it names ISO-8859-1). `cookies/resources/cookie.py` is answered too:
/// its `set` parameter, a JSON string or an array of them, is sent as `Set-Cookie` headers.
/// Anything else is a 404, except a document's navigation (a page's frame or popup), which
/// goes to `files`, serving the checkout as the server would.
///
/// The cookiestore pages only reach the server's cookies through these handlers, to set and
/// read them over HTTP, so this stands in for wptserve; requests are same-site and
/// credentialed.
@MainActor
final class CookieHelperServer: ResourceFetching {
  static let helperPath = "/cookiestore/resources/cookie_helper.py"
  static let setterPath = "/cookies/resources/cookie.py"

  /// The destinations of a document's navigation: a popup's and an iframe's.
  static let navigationDestinations: Set = ["document", "iframe"]

  let store: any CookieStore
  let files: any ResourceFetching

  init(store: any CookieStore, files: any ResourceFetching) {
    self.store = store
    self.files = files
  }

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    guard !Self.navigationDestinations.contains(request.destination) else {
      files.fetch(request, completion: completion)
      return
    }
    let store = store
    Task { @MainActor in
      completion(try? await Self.respond(to: request, store: store))
    }
  }

  /// A network error: the cookiestore pages reach the handlers only with `fetch()`, never with a
  /// synchronous `XMLHttpRequest`, and the store answers only asynchronously.
  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    nil
  }

  private static func respond(to request: ResourceRequest, store: any CookieStore) async throws
    -> ResourceResponse
  {
    guard let url = WebURL(request.url) else { return notFound(request) }
    let cookieRequest = CookieRequest(url: url, sameSiteStatus: .sameSite, method: request.method)
    switch url.path.serialized {
    case helperPath: return try await help(request, url: url, cookies: cookieRequest, store: store)
    case setterPath: return try await set(request, url: url, cookies: cookieRequest, store: store)
    default: return notFound(request)
    }
  }

  private static func notFound(_ request: ResourceRequest) -> ResourceResponse {
    ResourceResponse(status: 404, statusText: "Not Found", urlList: [request.url])
  }

  /// `cookie.py`: sends each cookie string of the `set` parameter as a `Set-Cookie` header.
  private static func set(
    _ request: ResourceRequest, url: WebURL, cookies: CookieRequest, store: any CookieStore
  ) async throws -> ResourceResponse {
    var headers = [HeaderEntry(name: "content-type", value: "application/json")]
    if let parameter = FormParameters(Array((url.query ?? "").utf8)).last("set") {
      let json = isomorphicDecoded(parameter)
      let decoder = JSONDecoder()
      let strings =
        try (try? decoder.decode([String].self, from: Data(json.utf8)))
        ?? [decoder.decode(String.self, from: Data(json.utf8))]
      for string in strings {
        headers.append(HeaderEntry(name: "set-cookie", value: string))
        try await store.receive(setCookie: SetCookieField.received(string), for: cookies)
      }
    }
    return ResourceResponse(
      status: 200, statusText: "OK", headers: headers, body: Array(#"{"success": true}"#.utf8),
      urlList: [request.url])
  }

  private static func isomorphicDecoded(_ bytes: [UInt8]) -> String {
    String(String.UnicodeScalarView(bytes.map { Unicode.Scalar($0) }))
  }

  /// `cookie_helper.py`: echoes the request's cookies, or sets those a POST names.
  private static func help(
    _ request: ResourceRequest, url: WebURL, cookies: CookieRequest, store: any CookieStore
  ) async throws -> ResourceResponse {
    var query = Array((url.query ?? "").utf8)
    if request.method == "POST" {
      query += Array("&".utf8) + (request.body ?? [])
    }
    let parameters = FormParameters(query)
    let charset = parameters.last("charset").map { String(decoding: $0, as: UTF8.self) }
    let isLatin1 = ["iso-8859-1", "latin1", "latin-1"].contains(charset?.lowercased() ?? "")
    var headers = [
      HeaderEntry(
        name: "content-type", value: "text/plain; charset=\(isLatin1 ? "iso-8859-1" : "utf-8")")
    ]
    var lines: [[UInt8]] = []
    if request.method == "POST" {
      for setCookie in parameters.all("set-cookie") {
        let value = isomorphicDecoded(setCookie)
        headers.append(HeaderEntry(name: "set-cookie", value: value))
        try await store.receive(setCookie: SetCookieField.received(value), for: cookies)
        lines.append(Array("set-cookie=".utf8) + FormParameters.quoted(setCookie))
      }
    } else {
      let cookie = try await store.cookieString(for: cookies)
      if !cookie.isEmpty {
        let bytes = cookie.unicodeScalars.map { UInt8(truncatingIfNeeded: $0.value) }
        lines.append(Array("cookie=".utf8) + FormParameters.quoted(bytes))
      }
    }
    let body = Array(lines.joined(separator: Array("\r\n".utf8)))
    return ResourceResponse(
      status: 200, statusText: "OK", headers: headers, body: body, urlList: [request.url])
  }
}
