@testable import Fetch

/// A port of web-platform-tests' `fetch/api/resources/status.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78): answers with the status `code` (200), the
/// reason `text` (`OMG`), the body `content`, a `Content-Type` of `type`, and the request's
/// method in `X-Request-Method`.
enum WPTStatus {
  static func response(to request: Request) -> Response {
    let parameters = WPTRedirect.queryParameters(request.currentURL.query ?? "")
    let value = { (name: String) in parameters.first { $0.name == name }?.value }
    var headerList = HeaderList()
    headerList.append(name: "Content-Type", value: value("type") ?? "")
    headerList.append(name: "X-Request-Method", value: request.method.rawValue)
    return Response(
      status: value("code").flatMap { Int($0) } ?? 200,
      statusMessage: value("text") ?? "OMG",
      headerList: headerList,
      body: .bytes(Array((value("content") ?? "").utf8))
    )
  }
}
