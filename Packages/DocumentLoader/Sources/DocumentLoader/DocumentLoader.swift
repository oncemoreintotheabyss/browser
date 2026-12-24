import DOM
import Fetch
import Foundation
import TextEncoding
import WebURL

/// Turns a URL, or bytes that came from one, into a parsed HTML document: the first step of
/// the HTML standard's loading pipeline.
///
/// `file`, `about`, and `data` URLs go to Fetch's scheme fetch; `http` and `https` URLs go
/// through the transport, Fetch by default. The bytes
/// are decoded with the encoding sniffing algorithm's result and parsed. When the encoding was
/// only tentative and the parser meets a `meta` that declares another one, the bytes are
/// parsed again with that encoding, as "change the encoding" says.
///
/// https://html.spec.whatwg.org/multipage/document-lifecycle.html#navigate-html
public struct DocumentLoader: Sendable {
  public var transport: any HTTPTransport

  /// The encoding sniffing algorithm's last resort.
  public var defaultEncoding: Encoding

  /// The parser's scripting flag. It only changes how `<noscript>` is parsed.
  public var isScriptingEnabled: Bool

  /// Whether a text file (`text/plain`, `text/css`, JavaScript, JSON) loads as a document whose
  /// body is one `pre` element holding its text, instead of being `unsupportedMIMEType`.
  public var loadsTextDocuments: Bool

  public init(
    transport: any HTTPTransport = FetchTransport(),
    defaultEncoding: Encoding = .windows1252,
    isScriptingEnabled: Bool = false,
    loadsTextDocuments: Bool = false
  ) {
    self.transport = transport
    self.defaultEncoding = defaultEncoding
    self.isScriptingEnabled = isScriptingEnabled
    self.loadsTextDocuments = loadsTextDocuments
  }

  /// Loads the document at `url`. A frame's document passes its container document as
  /// `parent`, whose encoding it takes when it declares none and the two are same origin.
  public func load(
    _ url: WebURL,
    parent: ParentDocument? = nil
  ) async throws(LoadingError) -> LoadedDocument {
    try await document(from: response(for: url), isLocal: url.scheme == "file", parent: parent)
  }

  /// The bytes at `url` and what came with them, without parsing: a file read from disk, or
  /// the transport's response. When neither says what type the bytes are, `contentType` is
  /// the type MIME sniffing computes from them.
  public func response(for url: WebURL) async throws(LoadingError) -> TransportResponse {
    Self.sniffingUnknownType(of: try await suppliedResponse(for: url))
  }

  /// The file or the transport's response, as it came.
  private func suppliedResponse(for url: WebURL) async throws(LoadingError) -> TransportResponse {
    switch url.scheme {
    case "about", "data", "file":
      return try await Self.localResponse(for: url)
    case "http", "https":
      do {
        return try await transport.fetch(url)
      } catch {
        throw .transportFailed(message: String(describing: error))
      }
    default:
      throw .unsupportedScheme(url.scheme)
    }
  }

  /// Parses a response that has already arrived. `isLocal` says the bytes came from this
  /// machine (a file, standard input), which turns on the sniffing algorithm's UTF-8 detection,
  /// as the standard suggests for local files. `parent` is a frame's container document.
  public func document(
    from response: TransportResponse,
    isLocal: Bool = false,
    parent: ParentDocument? = nil
  ) throws(LoadingError) -> LoadedDocument {
    if loadsTextDocuments, let textType = Self.textDocumentMIMEType(of: response) {
      return textDocument(from: response, mimeType: textType, isLocal: isLocal)
    }
    if let xmlType = Self.xmlMIMEType(of: response) {
      return xmlDocument(from: response, mimeType: xmlType)
    }
    let mimeType = try Self.htmlMIMEType(of: response)
    let origin = DocumentOrigin(response.url.origin)
    var encodingSniffer = sniffer(for: mimeType, isLocal: isLocal)
    encodingSniffer.parentEncoding = parent?.encoding(inheritedBy: origin)
    var parsed = HTMLDocumentParse(
      bytes: response.body,
      sniffed: encodingSniffer.sniff(response.body),
      isScriptingEnabled: isScriptingEnabled
    )
    parsed.tree.dom.setURL(response.url.serialized, of: parsed.document)
    parsed.tree.dom.setOrigin(origin, of: parsed.document)
    parsed.tree.dom.setEncodingName(parsed.sniffed.encoding.name, of: parsed.document)
    return LoadedDocument(
      tree: parsed.tree,
      document: parsed.document,
      url: response.url,
      mimeType: mimeType,
      encoding: parsed.sniffed.encoding,
      confidence: parsed.sniffed.confidence
    )
  }

  /// The text of an HTML response, decoded with the sniffing algorithm's result, without
  /// parsing it: for markup that is parsed some other way, as a fragment, say. With no parser,
  /// nothing changes the encoding later, and a tentative encoding stays tentative.
  public func decode(
    _ response: TransportResponse,
    isLocal: Bool = false
  ) throws(LoadingError) -> (text: String, encoding: SniffedEncoding) {
    let mimeType = try Self.htmlMIMEType(of: response)
    let sniffed = sniffer(for: mimeType, isLocal: isLocal).sniff(response.body)
    return (text: sniffed.encoding.decode(response.body), encoding: sniffed)
  }

  func sniffer(for mimeType: MIMEType, isLocal: Bool) -> EncodingSniffer {
    EncodingSniffer(
      transportCharset: mimeType["charset"],
      defaultEncoding: defaultEncoding,
      detectsUTF8: isLocal
    )
  }

  /// A `file`, `about`, or `data` URL's response from Fetch's scheme fetch, which never
  /// touches the network: a file's type comes from its extension.
  static func localResponse(for url: WebURL) async throws(LoadingError) -> TransportResponse {
    do {
      return try await FetchTransport.transportResponse(
        Fetcher().fetch(.navigation(to: url)), for: url)
    } catch let error as NetworkError where error.kind == .fileNotFound {
      let path = URL(string: url.serialized)?.path(percentEncoded: false) ?? url.serialized
      throw .unreadableFile(path: path)
    } catch {
      throw .transportFailed(message: String(describing: error))
    }
  }
}
