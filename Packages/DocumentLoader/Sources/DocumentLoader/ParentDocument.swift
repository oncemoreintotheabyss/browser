import DOM
import TextEncoding

/// What a frame's document needs of its container document: its character encoding and its
/// origin, for step 6 of the encoding sniffing algorithm.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#encoding-sniffing-algorithm
public struct ParentDocument: Sendable, Equatable {
  public var encoding: Encoding
  public var origin: DocumentOrigin

  public init(encoding: Encoding, origin: DocumentOrigin) {
    self.encoding = encoding
    self.origin = origin
  }

  /// A loaded document as the parent of a frame inside it.
  public init(_ loaded: LoadedDocument) {
    self.init(encoding: loaded.encoding, origin: loaded.tree.dom.origin(of: loaded.document))
  }

  /// The encoding a child document whose origin is `childOrigin` takes from this one: the
  /// parent's, when the two are same origin and it is not UTF-16, or else none.
  public func encoding(inheritedBy childOrigin: DocumentOrigin) -> Encoding? {
    guard origin == childOrigin, encoding != .utf16BE, encoding != .utf16LE else { return nil }
    return encoding
  }
}
