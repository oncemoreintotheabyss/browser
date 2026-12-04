import WebURL

/// An HTTP/1.1 request message (RFC 9112), as bytes: the request line with the origin-form
/// target, `Host`, the request's header list, and its body. `Connection: close` asks for one
/// request per connection, so the end of the response is unambiguous. Without an
/// `Accept-Encoding`, `identity` asks for no content coding: decoding is Fetch's, which sends
/// the codings it decodes.
///
/// https://www.rfc-editor.org/rfc/rfc9112#section-3
enum HTTP1Request {
  static func bytes(for request: Request) -> [UInt8] {
    let url = request.currentURL
    var target = url.path.serialized
    if let query = url.query { target += "?" + query }
    var headerList = HeaderList()
    if !request.headerList.contains("Host") {
      headerList.append(name: "Host", value: hostValue(of: url))
    }
    for header in request.headerList {
      headerList.append(header)
    }
    if !headerList.contains("Connection") {
      headerList.append(name: "Connection", value: "close")
    }
    if !headerList.contains("Accept-Encoding") {
      headerList.append(name: "Accept-Encoding", value: "identity")
    }
    var head = "\(request.method.rawValue) \(target) HTTP/1.1\r\n"
    for header in headerList {
      head += "\(header.name): \(header.value)\r\n"
    }
    head += "\r\n"
    return HTTPByte.isomorphicEncode(head) + (request.body ?? [])
  }

  /// The URL's host, and its port when it is not the scheme's default.
  static func hostValue(of url: WebURL) -> String {
    let host = url.host?.serialized ?? ""
    return url.port.map { "\(host):\($0)" } ?? host
  }
}
