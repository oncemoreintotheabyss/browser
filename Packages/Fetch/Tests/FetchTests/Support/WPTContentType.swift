@testable import Fetch

/// A port of web-platform-tests' `fetch/content-type/resources/content-type.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78): a response written by hand with a
/// `Content-Type` line per `value`, or one line of them joined by `,` with `single_header`,
/// read by the HTTP/1.1 parser the real network uses.
enum WPTContentType {
  static func response(to request: Request) throws -> Response {
    let parameters = WPTRedirect.allQueryParameters(request.currentURL.query ?? "")
    let values = parameters.filter { $0.name == "value" }.map(\.value)
    let isSingleHeader = parameters.contains { $0.name == "single_header" }
    let content = parameters.first { $0.name == "content" }?.value ?? "<b>hi</b>\n"
    var head = "HTTP/1.1 200 OK\r\nX-Content-Type-Options: nosniff\r\n"
    if isSingleHeader {
      head += "Content-Type: " + values.joined(separator: ",") + "\r\n"
    } else {
      for value in values { head += "Content-Type: " + value + "\r\n" }
    }
    let body = HTTPByte.isomorphicEncode(content)
    head += "Content-Length: \(body.count)\r\nConnection: close\r\n\r\n"
    var parser = HTTP1ResponseParser(isHeadRequest: request.method == .head)
    parser.append(HTTPByte.isomorphicEncode(head) + body)
    guard let response = try parser.response(isEndOfStream: true) else {
      throw NetworkError(.badServerResponse, "content-type.py: an incomplete response")
    }
    return response
  }
}
