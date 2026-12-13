import DocumentLoader
import Fetch

/// A parsed document with the bytes it was parsed from, so that it can be parsed again with
/// its scripts running, and its response's headers.
struct FetchedDocument: Sendable {
  var document: LoadedDocument
  var body: [UInt8]
  var headers: HeaderList = []

  /// What the document's requests carry as their client: its policies, from its headers and
  /// its `<meta http-equiv>` elements.
  var client: RequestClient {
    let metaPolicies = MetaContentSecurityPolicies(document: document).policies
    return .document(at: document.url, headers: headers, metaPolicies: metaPolicies)
  }

  /// The text the loader parsed: the body decoded with the encoding loading settled on.
  var text: String { document.encoding.decode(body) }
}
