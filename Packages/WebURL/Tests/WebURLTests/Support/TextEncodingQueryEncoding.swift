import TextEncoding
import WebURL

/// A query encoding over the TextEncoding package, as a document would pass
/// one to the URL parser. It lives in the tests so that WebURL itself
/// depends on no other package.
struct TextEncodingQueryEncoding: WebURL.QueryEncoding {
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
