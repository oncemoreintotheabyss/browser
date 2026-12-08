import HPACK

/// A response's header block read as HTTP/2 says (RFC 9113 section 8.3.2): exactly one
/// `:status` and no other pseudo-header field, pseudo-header fields before the rest, lowercase
/// names, and no connection-specific fields. A block that breaks these rules is malformed, an
/// error of its stream (section 8.1.1).
///
/// https://www.rfc-editor.org/rfc/rfc9113#section-8.3.2
enum HTTP2ResponseHead {
  /// The response the fields describe, without a body: a status of 100 to 199 is an interim
  /// response, which the caller skips.
  static func response(from fields: [HPACKHeaderField], streamID: UInt32) throws(HTTP2Error)
    -> Response
  {
    var status: Int?
    var headerList = HeaderList()
    for field in fields {
      let name = HTTPByte.isomorphicDecode(field.name)
      let value = HTTPByte.isomorphicDecode(field.value)
      guard name == name.lowercased() else { throw malformed(streamID, "an uppercase field name") }
      if name.hasPrefix(":") {
        guard name == ":status", status == nil, headerList.isEmpty,
          let code = Int(value), (100...999).contains(code), value.count == 3
        else { throw malformed(streamID, "the pseudo-header field \(name)") }
        status = code
        continue
      }
      guard !HTTP2RequestHead.connectionSpecificNames.contains(name) || name == "host" else {
        throw malformed(streamID, "the connection-specific field \(name)")
      }
      guard Header.isName(name), Header.isValue(value) else {
        throw malformed(streamID, "a field that is not valid")
      }
      headerList.append(name: name, value: value)
    }
    guard let status else { throw malformed(streamID, "no :status") }
    return Response(status: status, headerList: headerList)
  }

  private static func malformed(_ streamID: UInt32, _ what: String) -> HTTP2Error {
    .stream(streamID, .protocolError, "a malformed response: \(what)")
  }
}
