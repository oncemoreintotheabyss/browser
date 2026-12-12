@testable import Fetch

/// Ports of web-platform-tests' `fetch/cross-origin-resource-policy/resources/` handlers
/// (commit 81d7e265a21b36ca4e752e6359d2024d8fffba78).
enum WPTCrossOriginResourcePolicy {
  /// `hello.py`: "hello", with `Cross-Origin-Resource-Policy` from `corp` and the request's
  /// `Origin` allowed.
  static func hello(to request: Request) -> Response {
    let parameters = WPTRedirect.queryParameters(request.currentURL.query ?? "")
    var headerList = HeaderList()
    let policy = parameters.first { $0.name == "corp" }?.value ?? ""
    headerList.append(name: "Cross-Origin-Resource-Policy", value: policy)
    if let origin = request.headerList.get("Origin") {
      headerList.append(name: "Access-Control-Allow-Origin", value: origin)
    }
    return Response(status: 200, headerList: headerList, body: .bytes(Array("hello".utf8)))
  }

  /// `redirect.py`: a 302 to `redirectTo`, with `Cross-Origin-Resource-Policy` from `corp` if
  /// given.
  static func redirect(to request: Request) -> Response {
    let parameters = WPTRedirect.queryParameters(request.currentURL.query ?? "")
    let value = { (name: String) in parameters.first { $0.name == name }?.value }
    var headerList: HeaderList = [("Location", value("redirectTo") ?? "")]
    if let policy = value("corp") {
      headerList.append(name: "Cross-Origin-Resource-Policy", value: policy)
    }
    return Response(status: 302, headerList: headerList, body: .bytes([]))
  }
}
