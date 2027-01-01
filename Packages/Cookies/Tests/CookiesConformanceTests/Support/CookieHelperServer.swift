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
/// Anything else, such as a frame's document or the IDL an `idlharness` file reads, goes to
/// `files`, serving the checkout as the server would, and is a 404 outside the folders
/// `script/bootstrap` fetches, which the shared checkout has only when another package asked.
///
/// The cookiestore pages only reach the server's cookies through these handlers, to set and
/// read them over HTTP, so this stands in for wptserve; requests are same-site and
/// credentialed.
@MainActor
final class CookieHelperServer: ResourceFetching {
  static let helperPath = "/cookiestore/resources/cookie_helper.py"
  static let setterPath = "/cookies/resources/cookie.py"

  let store: any CookieStore
  let files: any ResourceFetching

  init(store: any CookieStore, files: any ResourceFetching) {
    self.store = store
    self.files = files
  }

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    guard let url = WebURL(request.url), let handler = Self.handler(for: url) else {
      serveFile(request, completion: completion)
      return
    }
    let store = store
    let cookies = CookieRequest(url: url, sameSiteStatus: .sameSite, method: request.method)
    Task { @MainActor in
      completion(try? await handler(request, url, cookies, store))
    }
  }

  private func serveFile(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    guard Self.isFetched(request.url) else {
      Task { @MainActor in completion(Self.notFound(request)) }
      return
    }
    files.fetch(request, completion: completion)
  }

  /// A page's own scripts are files. The handlers are a network error: the cookiestore pages
  /// reach them only with `fetch()`, never with a synchronous `XMLHttpRequest`, and the store
  /// answers only asynchronously.
  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    guard let url = WebURL(request.url), Self.handler(for: url) == nil else { return nil }
    return Self.isFetched(request.url)
      ? files.fetchSynchronously(request) : Self.notFound(request)
  }

  /// Whether `url` is in a folder `script/bootstrap` fetches.
  private static func isFetched(_ url: String) -> Bool {
    let path = WebURL(url)?.path.serialized ?? ""
    return WPTNotRunYetTests.fetchedFolders.contains { path.hasPrefix("/\($0)/") }
  }

  private static func notFound(_ request: ResourceRequest) -> ResourceResponse {
    ResourceResponse(status: 404, statusText: "Not Found", urlList: [request.url])
  }

  private typealias Handler =
    @MainActor (ResourceRequest, WebURL, CookieRequest, any CookieStore) async throws ->
    ResourceResponse

  /// The handler wptserve runs at a URL's path, or nil for a file.
  private static func handler(for url: WebURL) -> Handler? {
    switch url.path.serialized {
    case helperPath: help
    case setterPath: set
    default: nil
    }
  }

  /// `cookie.py`: sends each cookie string of the `set` parameter as a `Set-Cookie` header.
  private static func set(
    _ request: ResourceRequest, _ url: WebURL, _ cookies: CookieRequest, _ store: any CookieStore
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
    _ request: ResourceRequest, _ url: WebURL, _ cookies: CookieRequest, _ store: any CookieStore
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
