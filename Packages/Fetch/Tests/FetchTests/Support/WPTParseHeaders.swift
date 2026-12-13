@testable import Fetch

/// A port of web-platform-tests' `xhr/resources/parse-headers.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78): an empty response with `My-Custom-Header` set to
/// the bytes of `my-custom-header`, written as wptserve writes it and read by the HTTP/1.1
/// parser the real network uses.
enum WPTParseHeaders {
  static func response(to request: Request) throws -> Response {
    let parameters = WPTRedirect.queryParameters(request.currentURL.query ?? "")
    var head = "HTTP/1.1 200 OK\r\nContent-Length: 0\r\n"
    if let value = parameters.first(where: { $0.name == "my-custom-header" })?.value {
      head += "My-Custom-Header: " + value + "\r\n"
    }
    return try WPTStaticFile.parse(HTTPByte.isomorphicEncode(head + "\r\n"))
  }
}
