import DOM
import WebURL

extension DocumentOrigin {
  /// The DOM's origin for a URL's origin: a tuple origin by its serialization, and a new
  /// opaque origin, unlike every other, for an opaque one.
  ///
  /// https://html.spec.whatwg.org/multipage/document-lifecycle.html#initialise-the-document-object
  init(_ origin: WebURL.Origin) {
    switch origin {
    case .opaque: self = .opaque(OpaqueOriginID())
    case .tuple: self = .tuple(origin.serialized)
    }
  }
}
