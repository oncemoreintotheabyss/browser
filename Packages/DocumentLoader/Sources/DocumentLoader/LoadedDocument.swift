import DOM
import DocumentParser
import TextEncoding
import WebURL
import XMLSyntax

/// A parsed document and what loading found out about it.
public struct LoadedDocument: Sendable {
  /// The tree the document was parsed into.
  public var tree: DocumentTree

  /// The document node in `tree`.
  public var document: NodeID

  /// The document's URL: the response's final URL, after redirects.
  public var url: WebURL

  /// The response's MIME type.
  public var mimeType: MIMEType

  /// The document's character encoding, what its bytes were decoded with.
  public var encoding: Encoding

  /// How the encoding was arrived at: certain from a byte order mark, the transport, or a
  /// `meta` the parser met; tentative from the prescan or the default.
  public var confidence: Confidence

  /// For an XML document, the error that stopped decoding or parsing it, if one did: the
  /// document then holds what was built before it. Showing the error is the caller's.
  public var xmlError: XMLSyntaxError?

  public init(
    tree: DocumentTree,
    document: NodeID,
    url: WebURL,
    mimeType: MIMEType,
    encoding: Encoding,
    confidence: Confidence
  ) {
    self.tree = tree
    self.document = document
    self.url = url
    self.mimeType = mimeType
    self.encoding = encoding
    self.confidence = confidence
  }
}

/// Why a document could not be loaded.
public enum LoadingError: Error, Equatable, Sendable {
  /// The file a `file` URL names could not be read.
  case unreadableFile(path: String)

  /// The response is not HTML. Only HTML documents are loaded for now.
  case unsupportedMIMEType(MIMEType)

  /// Only `file`, `http`, and `https` URLs are loaded.
  case unsupportedScheme(String)

  /// The transport failed before a response arrived.
  case transportFailed(message: String)

  /// A short description for people.
  public var message: String {
    switch self {
    case .unreadableFile(let path): "cannot read \(path)"
    case .unsupportedMIMEType(let mimeType): "\(mimeType.essence) is not HTML"
    case .unsupportedScheme(let scheme): "cannot load \(scheme): URLs"
    case .transportFailed(let message): message
    }
  }
}
