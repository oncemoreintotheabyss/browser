import Foundation
import MIMESniffing
import TextEncoding
import UniformTypeIdentifiers
import WebURL

/// Turns a URL, or bytes that came from one, into a parsed HTML document: the first step of
/// the HTML standard's loading pipeline.
///
/// `file` URLs are read from disk; `http` and `https` URLs go through the transport. The bytes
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

  public init(
    transport: any HTTPTransport = URLSessionTransport(),
    defaultEncoding: Encoding = .windows1252,
    isScriptingEnabled: Bool = false
  ) {
    self.transport = transport
    self.defaultEncoding = defaultEncoding
    self.isScriptingEnabled = isScriptingEnabled
  }

  /// Loads the document at `url`.
  public func load(_ url: WebURL) async throws(LoadingError) -> LoadedDocument {
    try await document(from: response(for: url), isLocal: url.scheme == "file")
  }

  /// The bytes at `url` and what came with them, without parsing: a file read from disk, or
  /// the transport's response.
  public func response(for url: WebURL) async throws(LoadingError) -> TransportResponse {
    switch url.scheme {
    case "file":
      return try Self.readFile(url)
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
  /// as the standard suggests for local files.
  public func document(
    from response: TransportResponse,
    isLocal: Bool = false
  ) throws(LoadingError) -> LoadedDocument {
    let mimeType = try Self.htmlMIMEType(of: response)
    let parsed = HTMLDocumentParse(
      bytes: response.body,
      sniffed: sniffer(for: mimeType, isLocal: isLocal).sniff(response.body),
      isScriptingEnabled: isScriptingEnabled
    )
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

  /// The response's computed MIME type, which must be HTML: the MIME Sniffing Standard's
  /// algorithm for a browsing context, with the supplied type extracted from `Content-Type`.
  /// A response without a usable one is sniffed, scriptable types included.
  ///
  /// https://mimesniff.spec.whatwg.org/#sniffing-in-a-browsing-context
  static func htmlMIMEType(of response: TransportResponse) throws(LoadingError) -> MIMEType {
    let metadata = ResourceMetadata(contentType: response.contentType)
    let mimeType = MIMETypeSniffer().computedMIMEType(of: response.body, metadata: metadata)
    guard mimeType.isHTML else { throw .unsupportedMIMEType(mimeType) }
    return mimeType
  }

  private func sniffer(for mimeType: MIMEType, isLocal: Bool) -> EncodingSniffer {
    EncodingSniffer(
      transportCharset: mimeType["charset"],
      defaultEncoding: defaultEncoding,
      detectsUTF8: isLocal
    )
  }

  /// A file's bytes, with the MIME type its extension implies as the content type.
  static func readFile(_ url: WebURL) throws(LoadingError) -> TransportResponse {
    guard let fileURL = URL(string: url.serialized), fileURL.isFileURL else {
      throw .unreadableFile(path: url.serialized)
    }
    let path = fileURL.path(percentEncoded: false)
    guard let data = FileManager.default.contents(atPath: path) else {
      throw .unreadableFile(path: path)
    }
    let contentType = UTType(filenameExtension: fileURL.pathExtension)?.preferredMIMEType
    return TransportResponse(url: url, contentType: contentType, body: Array(data))
  }
}
