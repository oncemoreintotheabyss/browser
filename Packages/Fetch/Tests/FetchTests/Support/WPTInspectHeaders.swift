import WebURL

@testable import Fetch

/// A port of web-platform-tests' `fetch/api/resources/inspect-headers.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78): echoes each request header named in `headers`
/// (separated by `|`) as `x-request-<name>`, and with `cors` allows the request's `Origin`
/// (or any origin) to read them, with credentials. The tests read what it echoes from the
/// requests `FixtureNetwork` received; the echo is kept so the responses match upstream.
enum WPTInspectHeaders {
  static func response(to request: Request) -> Response {
    let parameters = WPTRedirect.queryParameters(request.currentURL.query ?? "")
    let value = { (name: String) in parameters.first { $0.name == name }?.value }
    let checked = value("headers")?.split(separator: "|").map(String.init) ?? []
    var headerList = HeaderList()
    for name in checked {
      if let header = request.headerList.get(name) {
        headerList.append(name: "x-request-" + name, value: header)
      }
    }
    if value("cors") != nil {
      let origin = request.headerList.get("Origin") ?? "*"
      headerList.append(name: "Access-Control-Allow-Origin", value: origin)
      headerList.append(name: "Access-Control-Allow-Credentials", value: "true")
      headerList.append(name: "Access-Control-Allow-Methods", value: "GET, POST, HEAD")
      let exposed = checked.map { "x-request-" + $0 }.joined(separator: ", ")
      headerList.append(name: "Access-Control-Expose-Headers", value: exposed)
      let allowed = value("allow_headers") ?? request.headerList.map(\.name).joined(separator: ", ")
      headerList.append(name: "Access-Control-Allow-Headers", value: allowed)
    }
    headerList.append(name: "content-type", value: "text/plain")
    return Response(status: 200, headerList: headerList, body: .bytes([]))
  }
}
