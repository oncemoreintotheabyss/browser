import WebURL

@testable import Fetch

/// A port of web-platform-tests' `fetch/api/resources/preflight.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78), without its stash: it allows each origin in
/// `origin` (split at `, `, one `Access-Control-Allow-Origin` each) or any origin, answers a
/// CORS-preflight request with the methods and headers its query allows, and echoes the
/// request's `Origin` and `Referer` as `x-origin` and `x-referrer`. Whether a preflight was
/// made, which upstream keeps in the stash, the tests read from the requests `FixtureNetwork`
/// received.
enum WPTPreflight {
  static func response(to request: Request) -> Response {
    let parameters = WPTRedirect.queryParameters(request.currentURL.query ?? "")
    let value = { (name: String) in parameters.first { $0.name == name }?.value }
    var headerList: HeaderList = [("Content-Type", "text/plain")]
    if let origins = value("origin") {
      for origin in origins.split(separator: ", ", omittingEmptySubsequences: false) {
        headerList.append(name: "Access-Control-Allow-Origin", value: String(origin))
      }
    } else {
      headerList.append(name: "Access-Control-Allow-Origin", value: "*")
    }
    if value("credentials") != nil {
      headerList.append(name: "Access-Control-Allow-Credentials", value: "true")
    }
    if request.method == Method("OPTIONS") {
      return preflightResponse(to: request, value: value, headerList: headerList)
    }
    let exposed = [
      "x-did-preflight", "x-control-request-headers", "x-referrer", "x-preflight-referrer",
      "x-origin",
    ]
    headerList.append(
      name: "Access-Control-Expose-Headers", value: exposed.joined(separator: ", "))
    headerList.append(name: "x-referrer", value: request.headerList.get("Referer") ?? "")
    headerList.append(name: "x-origin", value: request.headerList.get("Origin") ?? "")
    return Response(status: 200, headerList: headerList, body: .bytes([]))
  }

  /// The answer to an `OPTIONS` request: 400 without `Access-Control-Request-Method` or with
  /// an `Accept` other than `*/*`, else `preflight_status` (200 by default) with what the
  /// query allows.
  private static func preflightResponse(
    to request: Request,
    value: (String) -> String?,
    headerList: HeaderList
  ) -> Response {
    let isValid =
      request.headerList.contains("Access-Control-Request-Method")
      && request.headerList.get("Accept") == "*/*"
    guard isValid else { return Response(status: 400, headerList: headerList, body: .bytes([])) }
    var headerList = headerList
    let allowed = [
      ("max_age", "Access-Control-Max-Age"), ("allow_headers", "Access-Control-Allow-Headers"),
      ("allow_methods", "Access-Control-Allow-Methods"),
    ]
    for (parameter, name) in allowed {
      if let allowedValue = value(parameter) { headerList.append(name: name, value: allowedValue) }
    }
    let status = value("preflight_status").flatMap(Int.init) ?? 200
    return Response(status: status, headerList: headerList, body: .bytes([]))
  }
}
