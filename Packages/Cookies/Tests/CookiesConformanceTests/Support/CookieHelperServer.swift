import Cookies
import Foundation
import ScriptEngineInterface
import WebURL

/// web-platform-tests' `cookiestore/resources/cookie_helper.py`, answered against the page's
/// own store as a network round trip would carry the cookies: a GET echoes the request's
/// `Cookie` header in the body as `cookie=` and its bytes percent-encoded, and a POST sends
/// each `set-cookie` parameter of its query and form body as a `Set-Cookie` header, echoing
/// them as `set-cookie=` lines. The body is `text/plain` in the `charset` parameter's
/// encoding (UTF-8 unless it names ISO-8859-1). Anything else is a 404, except a document's
/// navigation (a page's frame or popup), which goes to `files`, serving the checkout as the
/// server would.
///
/// The cookiestore pages only reach the server's cookies through this handler, to set and read
/// them over HTTP, so this stands in for wptserve; requests are same-site and credentialed.
@MainActor
final class CookieHelperServer: ResourceFetching {
  static let path = "/cookiestore/resources/cookie_helper.py"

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

  /// A network error: the cookiestore pages reach the helper only with `fetch()`, never with a
  /// synchronous `XMLHttpRequest`, and the store answers only asynchronously.
  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    nil
  }

  private static func respond(to request: ResourceRequest, store: any CookieStore) async throws
    -> ResourceResponse
  {
    guard let url = WebURL(request.url), url.path.serialized == path else {
      return ResourceResponse(status: 404, statusText: "Not Found", urlList: [request.url])
    }
    let cookieRequest = CookieRequest(url: url, sameSiteStatus: .sameSite, method: request.method)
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
        let value = String(String.UnicodeScalarView(setCookie.map { Unicode.Scalar($0) }))
        headers.append(HeaderEntry(name: "set-cookie", value: value))
        try await store.receive(setCookie: SetCookieField.received(value), for: cookieRequest)
        lines.append(Array("set-cookie=".utf8) + FormParameters.quoted(setCookie))
      }
    } else {
      let cookie = try await store.cookieString(for: cookieRequest)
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
