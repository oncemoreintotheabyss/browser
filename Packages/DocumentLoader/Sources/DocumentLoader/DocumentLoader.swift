import Foundation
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
    switch url.scheme {
    case "file":
      return try document(from: Self.readFile(url), isLocal: true)
    case "http", "https":
      let response: TransportResponse
      do {
        response = try await transport.fetch(url)
      } catch {
        throw .transportFailed(message: String(describing: error))
      }
      return try document(from: response)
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
    let mimeType = Self.mimeType(of: response)
    guard mimeType.isHTML else { throw .unsupportedMIMEType(mimeType) }
    let sniffer = EncodingSniffer(
      transportCharset: mimeType["charset"],
      defaultEncoding: defaultEncoding,
      detectsUTF8: isLocal
    )
    let parsed = HTMLDocumentParse(
      bytes: response.body,
      sniffed: sniffer.sniff(response.body),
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

  /// The response's MIME type. Without a `Content-Type` that parses, it is taken to be HTML:
  /// the MIME Sniffing Standard's rules for unknown types are not implemented yet.
  static func mimeType(of response: TransportResponse) -> MIMEType {
    response.contentType.flatMap(MIMEType.extract(fromContentType:))
      ?? MIMEType(type: "text", subtype: "html")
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
