import HPACK

/// A request's header fields for HTTP/2 (RFC 9113 section 8.3.1): the pseudo-header fields
/// `:method`, `:scheme`, `:authority`, and `:path` first, then the header list with one field per
/// name, lowercase, without the fields that only mean something to an HTTP/1.1 connection (section
/// 8.2.2). `Host` becomes `:authority`. `Authorization` and `Proxy-Authorization` are never
/// indexed (RFC 7541 section 7.1.3).
///
/// https://www.rfc-editor.org/rfc/rfc9113#section-8.3.1
enum HTTP2RequestHead {
  /// Fields an HTTP/2 request must not carry.
  static let connectionSpecificNames: Set<String> = [
    "connection", "host", "keep-alive", "proxy-connection", "transfer-encoding", "upgrade",
  ]

  static let sensitiveNames: Set<String> = ["authorization", "proxy-authorization"]

  static func fields(for request: Request) -> [HPACKHeaderField] {
    let url = request.currentURL
    var path = url.path.serialized
    if let query = url.query { path += "?" + query }
    let authority = request.headerList.get("Host") ?? HTTP1Request.hostValue(of: url)
    var fields = [
      field(":method", request.method.rawValue),
      field(":scheme", url.scheme),
      field(":authority", authority),
      field(":path", path),
    ]
    for header in request.headerList.combinedInOrder() {
      let name = header.name.lowercased()
      guard !connectionSpecificNames.contains(name) else { continue }
      // TE may only say "trailers" (section 8.2.2).
      if name == "te", header.value.lowercased() != "trailers" { continue }
      fields.append(field(name, header.value, isSensitive: sensitiveNames.contains(name)))
    }
    if !request.headerList.contains("Accept-Encoding") {
      fields.append(field("accept-encoding", "identity"))
    }
    return fields
  }

  /// A field from Fetch's strings, whose code points are octets.
  static func field(_ name: String, _ value: String, isSensitive: Bool = false) -> HPACKHeaderField
  {
    HPACKHeaderField(
      name: HTTPByte.isomorphicEncode(name),
      value: HTTPByte.isomorphicEncode(value),
      isSensitive: isSensitive)
  }
}
