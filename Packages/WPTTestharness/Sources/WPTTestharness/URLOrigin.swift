import DOM
import ScriptEngineInterface

/// The origin of a document the harness loads, from its URL.
///
/// https://html.spec.whatwg.org/multipage/document-sequences.html#determining-the-origin
enum URLOrigin {
  /// The origin of `url` as the page's URL parser gives it, or a new opaque origin when that
  /// is opaque (a `data:` URL's), the URL does not parse, or the document's origin is
  /// sandboxed. Nil without a parser, which leaves a document its new opaque origin.
  static func origin(
    of url: String, isSandboxed: Bool, urls: (any URLParsing)?
  ) -> DocumentOrigin? {
    guard !isSandboxed else { return .opaque(OpaqueOriginID()) }
    guard let urls else { return nil }
    guard let serialized = urls.parse(url, base: nil)?.origin, serialized != "null" else {
      return .opaque(OpaqueOriginID())
    }
    return .tuple(serialized)
  }
}
