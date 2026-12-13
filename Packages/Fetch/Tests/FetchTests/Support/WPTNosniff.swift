@testable import Fetch

/// A port of web-platform-tests' `fetch/nosniff/resources/nosniff.py` (commit
/// 81d7e265a21b36ca4e752e6359d2024d8fffba78): a response written by hand, a script of type
/// `x/x` with the header lines `nosniff` gives, read by the HTTP/1.1 parser the real network
/// uses. A head the parser rejects is a network error.
enum WPTNosniff {
  static func response(to request: Request) throws -> Response {
    let parameters = WPTRedirect.queryParameters(request.currentURL.query ?? "")
    let lines = parameters.first { $0.name == "nosniff" }?.value ?? ""
    let head =
      "HTTP/1.1 220 YOU HAVE NO POWER HERE\r\nContent-Length: 22\r\nConnection: close\r\n"
      + "Content-Type: x/x\r\n" + lines + "\r\n\r\n"
    var parser = HTTP1ResponseParser(isHeadRequest: false)
    parser.append(HTTPByte.isomorphicEncode(head) + Array("// nothing to see here".utf8))
    guard let response = try parser.response(isEndOfStream: true) else {
      throw NetworkError(.badServerResponse, "nosniff.py: an incomplete response")
    }
    return response
  }
}
