import Infra
import WebURL

/// An HTTP/1.1 request message (RFC 9112), as bytes: the request line with the origin-form
/// target, `Host`, `Connection`, the request's header list with one line per name, and its
/// body. `Connection` is `keep-alive`, as browsers send it, unless the request has its own:
/// an HTTP/1.1 connection persists without it (RFC 9112 section 9.3).
/// Without an `Accept-Encoding`, `identity` asks for no content coding: decoding is Fetch's,
/// which sends the codings it decodes.
///
/// https://www.rfc-editor.org/rfc/rfc9112#section-3
enum HTTP1Request {
  /// The message; with the target in absolute form, the whole URL without its fragment, for
  /// an HTTP proxy that forwards it (section 3.2.2).
  static func bytes(for request: Request, isAbsoluteForm: Bool = false) -> [UInt8] {
    let url = request.currentURL
    let target = target(of: url, isAbsoluteForm: isAbsoluteForm)
    var headerList = HeaderList()
    if !request.headerList.contains("Host") {
      headerList.append(name: "Host", value: hostValue(of: url))
    }
    if !request.headerList.contains("Connection") {
      headerList.append(name: "Connection", value: "keep-alive")
    }
    for header in request.headerList.combinedInOrder() {
      headerList.append(header)
    }
    if !headerList.contains("Accept-Encoding") {
      headerList.append(name: "Accept-Encoding", value: "identity")
    }
    var head = "\(request.method.rawValue) \(target) HTTP/1.1\r\n"
    for header in headerList {
      head += "\(header.name): \(header.value)\r\n"
    }
    head += "\r\n"
    return head.isomorphicEncoded() + (request.body ?? [])
  }

  /// The request line's target: the path and query (origin form), or the whole URL without
  /// its fragment (absolute form).
  static func target(of url: WebURL, isAbsoluteForm: Bool) -> String {
    if isAbsoluteForm { return String(url.serialized.prefix { $0 != "#" }) }
    var target = url.path.serialized
    if let query = url.query { target += "?" + query }
    return target
  }

  /// The URL's host, and its port when it is not the scheme's default.
  static func hostValue(of url: WebURL) -> String {
    let host = url.host?.serialized ?? ""
    return url.port.map { "\(host):\($0)" } ?? host
  }
}
