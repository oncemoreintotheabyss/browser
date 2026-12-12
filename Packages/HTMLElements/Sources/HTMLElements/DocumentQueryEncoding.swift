import DOM
import TextEncoding
import WebURL

/// A document's encoding as the URL parser takes it: "encode or fail" with a
/// new TextEncoding encoder for each query.
struct DocumentQueryEncoding: WebURL.QueryEncoding {
  var encoding: Encoding

  func encodeOrFail(_ query: String) -> [WebURL.EncodedQueryRun] {
    var encoder = StreamingEncoder(encoding: encoding)
    var scalars = query.unicodeScalars.makeIterator()
    var runs: [WebURL.EncodedQueryRun] = []
    while true {
      var bytes: [UInt8] = []
      let unencodable = encoder.encodeOrFail(&scalars, into: &bytes)
      runs.append(WebURL.EncodedQueryRun(bytes: bytes, unencodable: unencodable))
      if unencodable == nil { return runs }
    }
  }
}

extension DOMTree {
  /// The encoding to parse URLs in `node`'s node document with: its output
  /// encoding, or nil for UTF-8 (and for a name that is no encoding), which
  /// the parser uses anyway.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#encoding-parsing-a-url
  func queryEncoding(of node: NodeID) -> DocumentQueryEncoding? {
    guard let encoding = Encoding(label: encodingName(of: node))?.outputEncoding,
      encoding != .utf8
    else { return nil }
    return DocumentQueryEncoding(encoding: encoding)
  }

  /// "Encoding-parse a URL": `input` against the document base URL of
  /// `node`'s node document, the query in the document's encoding.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#encoding-parsing-a-url
  func encodingParseURL(_ input: String, relativeTo node: NodeID) -> WebURL? {
    WebURL(input, base: baseURL(of: node), queryEncoding: queryEncoding(of: node))
  }
}
