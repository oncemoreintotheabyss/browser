import Synchronization
import WebURL

@testable import Fetch

/// A port of web-platform-tests' `fetch/api/resources/preflight.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78). It allows each origin in `origin` (split at `, `,
/// one `Access-Control-Allow-Origin` each) or any origin, answers a CORS-preflight request with
/// the methods and headers its query allows, and echoes the request's `Origin` and `Referer` as
/// `x-origin` and `x-referrer`. What it keeps in wptserve's stash under `token` (whether a
/// preflight was made, its `Access-Control-Request-Headers` and `Referer`, how many there
/// were) it keeps in the stash its network passes in; `clear-stash`, `options-count`, and
/// `fail-next` read and change it as upstream's do.
enum WPTPreflight {
  /// What the handler keeps per token.
  struct Stash {
    var controlRequestHeaders: String? = ""
    var preflight = "0"
    var preflightReferrer = ""
    var preflightUserAgent = ""
    var optionsCount = 0
    var failNext = false
  }

  /// wptserve's stash, for this handler: taking a token's data removes it.
  final class Stashes: Sendable {
    private let entries = Mutex<[String: Stash]>([:])

    func take(_ token: String) -> Stash? { entries.withLock { $0.removeValue(forKey: token) } }

    func put(_ token: String, _ stash: Stash) { entries.withLock { $0[token] = stash } }
  }

  static func response(to request: Request, stash: Stashes) -> Response {
    var handler = Handler(request: request, stash: stash)
    return handler.respond()
  }

  /// One run of the handler: the stash it took and the headers it is building.
  struct Handler {
    let request: Request
    let stash: Stashes
    let parameters: [(name: String, value: String)]
    let token: String?
    var data: Stash
    var headerList: HeaderList = [("Content-Type", "text/plain")]

    init(request: Request, stash: Stashes) {
      self.request = request
      self.stash = stash
      parameters = WPTRedirect.queryParameters(request.currentURL.query ?? "")
      let token = parameters.first { $0.name == "token" }?.value
      self.token = token
      data = token.flatMap(stash.take) ?? Stash()
    }

    func value(_ name: String) -> String? { parameters.first { $0.name == name }?.value }

    func has(_ name: String) -> Bool { value(name) != nil }

    func put() {
      guard let token else { return }
      stash.put(token, data)
    }

    func text(_ body: String, status: Int = 200) -> Response {
      Response(status: status, headerList: headerList, body: .bytes(Array(body.utf8)))
    }

    mutating func respond() -> Response {
      let isPreflight = request.method == Method("OPTIONS")
      if !isPreflight, data.failNext {
        data.failNext = false
      } else {
        allowOrigins()
      }
      if has("clear-stash") { return text(data.preflight == "1" ? "1" : "0") }
      if has("options-count") {
        put()
        return text(String(data.optionsCount))
      }
      if has("fail-next") {
        data.failNext = true
        put()
        return text("1")
      }
      if has("credentials") {
        headerList.append(name: "Access-Control-Allow-Credentials", value: "true")
      }
      if isPreflight { return preflightResponse() }
      return actualResponse()
    }

    mutating func allowOrigins() {
      guard let origins = value("origin") else {
        headerList.append(name: "Access-Control-Allow-Origin", value: "*")
        return
      }
      for origin in origins.split(separator: ", ", omittingEmptySubsequences: false) {
        headerList.append(name: "Access-Control-Allow-Origin", value: String(origin))
      }
    }

    /// The answer to an `OPTIONS` request: 400 without `Access-Control-Request-Method` or with
    /// an `Accept` other than `*/*`, else `preflight_status` (200 by default) with what the
    /// query allows.
    mutating func preflightResponse() -> Response {
      let isValid =
        request.headerList.contains("Access-Control-Request-Method")
        && request.headerList.get("Accept") == "*/*"
      guard isValid else { return Response(status: 400, body: .bytes([])) }
      if has("control_request_headers") {
        data.controlRequestHeaders = request.headerList.get("Access-Control-Request-Headers")
      }
      let allowed = [
        ("max_age", "Access-Control-Max-Age"), ("allow_headers", "Access-Control-Allow-Headers"),
        ("allow_methods", "Access-Control-Allow-Methods"),
      ]
      for (parameter, name) in allowed {
        if let allowedValue = value(parameter) {
          headerList.append(name: name, value: allowedValue)
        }
      }
      data.preflight = "1"
      data.preflightReferrer = request.headerList.get("Referer") ?? ""
      data.preflightUserAgent = request.headerList.get("User-Agent") ?? ""
      data.optionsCount += 1
      put()
      return text("", status: value("preflight_status").flatMap(Int.init) ?? 200)
    }

    /// The answer to the request itself: what the stash knows, as `x-` headers it exposes.
    mutating func actualResponse() -> Response {
      if has("checkUserAgentHeaderInPreflight"),
        request.headerList.get("User-Agent") != data.preflightUserAgent
      {
        return text("ERROR: No user-agent header in preflight", status: 400)
      }
      let exposed = [
        "x-did-preflight", "x-control-request-headers", "x-referrer", "x-preflight-referrer",
        "x-origin",
      ]
      headerList.append(
        name: "Access-Control-Expose-Headers", value: exposed.joined(separator: ", "))
      headerList.append(name: "x-did-preflight", value: data.preflight)
      if let controlRequestHeaders = data.controlRequestHeaders {
        headerList.append(name: "x-control-request-headers", value: controlRequestHeaders)
      }
      headerList.append(name: "x-preflight-referrer", value: data.preflightReferrer)
      headerList.append(name: "x-referrer", value: request.headerList.get("Referer") ?? "")
      headerList.append(name: "x-origin", value: request.headerList.get("Origin") ?? "")
      put()
      return text("")
    }
  }
}
