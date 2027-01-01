import Cookies
import DocumentLoader
import EngineInterface
import Fetch
import MIMESniffing
import WebURL

/// Fetches and parses a document, off the main actor.
///
/// `http` and `https` go to the transport directly rather than through
/// `DocumentLoader.load`, because the loader turns a transport's error into a
/// message and the page needs its kind (a host not found, a timeout). The
/// bytes are then handed to the loader to sniff and parse. Every other scheme
/// is the loader's: it reads `file` URLs and refuses the rest.
struct DocumentFetcher: Sendable {
  let transport: any HTTPTransport

  /// What fetches the documents' subresources: Fetch's own fetcher (with
  /// its cookie store) when the transport is Fetch's, else the transport.
  var subresourceFetcher: any SubresourceFetching {
    requestFetcher ?? TransportSubresourceFetcher(transport: transport)
  }

  /// Fetch's own fetcher, when the transport is Fetch's: what the documents' scripts fetch
  /// through.
  var requestFetcher: Fetcher? { (transport as? FetchTransport)?.fetcher }

  /// The engine's cookie store, when `document.cookie` can use it: one that answers at once,
  /// as the attribute must.
  var documentCookieStore: (any SynchronousCookieStore)? {
    requestFetcher?.cookieStore as? any SynchronousCookieStore
  }

  @concurrent
  func document(at url: WebURL) async throws(LoadFailure) -> LoadedDocument {
    try await fetchedDocument(at: url).document
  }

  /// The document with the bytes it was parsed from. A response that is
  /// not a document is a failure here; a navigation uses ``resource(at:)``
  /// to download it.
  @concurrent
  func fetchedDocument(at url: WebURL) async throws(LoadFailure) -> FetchedDocument {
    switch try await resource(at: url) {
    case .document(let fetched):
      return fetched
    case .file(_, .unsupported(let reason)):
      throw LoadFailure(loadingError: reason)
    case .file(_, .attachment):
      throw LoadFailure(reason: .other, description: "the server asks to save it, not show it")
    }
  }

  /// What `url` answers, the body handed over as it arrives, for a
  /// download: `http` and `https` stream through the transport; other
  /// schemes are read whole by the loader and handed over at once.
  func stream(_ url: WebURL) async throws -> TransportStream {
    switch url.scheme {
    case "http", "https":
      return try await transport.fetchStreaming(url)
    default:
      let response = try await DocumentLoader(transport: transport).response(for: url)
      return TransportStream(
        url: response.url, contentType: response.contentType,
        contentDisposition: response.contentDisposition,
        expectedLength: Int64(response.body.count),
        body: AsyncThrowingStream {
          $0.yield(response.body)
          $0.finish()
        },
        urlList: response.urlList)
    }
  }

  /// The document at `url`, or the response itself when it is of a type
  /// that is not shown. A text file (`text/plain`, `text/css`, JavaScript,
  /// JSON) is shown as a document whose body is one `pre` holding its text.
  @concurrent
  func resource(at url: WebURL) async throws(LoadFailure) -> FetchedResource {
    let loader = DocumentLoader(transport: transport, loadsTextDocuments: true)
    let start = ContinuousClock.now
    defer { TimingLog.log("Fetch and parse of \(url.serialized)", since: start) }
    let response: TransportResponse
    switch url.scheme {
    case "http", "https":
      do {
        response = try await transport.fetch(url)
      } catch {
        throw LoadFailure(transportError: error)
      }
    default:
      do {
        response = try await loader.response(for: url)
      } catch {
        throw LoadFailure(loadingError: error)
      }
    }
    if DownloadFilename.isAttachment(contentDisposition: response.contentDisposition) {
      return .file(response, notShownBecause: .attachment)
    }
    do {
      let document = try TimingLog.measure("Parse of \(url.serialized)") {
        () throws(LoadingError) -> LoadedDocument in
        try loader.document(from: response, isLocal: url.scheme == "file")
      }
      return .document(
        FetchedDocument(document: document, body: response.body, headers: response.headers))
    } catch .unsupportedMIMEType(let type) {
      if type.isImage, let imageDocument = ImageDocument.response(showing: response) {
        return try imageResource(
          imageDocument, type: type, isLocal: url.scheme == "file", loader: loader)
      }
      return .file(response, notShownBecause: .unsupported(.unsupportedMIMEType(type)))
    } catch {
      throw LoadFailure(loadingError: error)
    }
  }

  /// The document that `html` is, as if `url` had answered with it.
  @concurrent
  func resource(html: String, at url: WebURL) async throws(LoadFailure) -> FetchedResource {
    let response = TransportResponse(
      url: url, contentType: "text/html;charset=utf-8", body: Array(html.utf8))
    do {
      let document = try DocumentLoader(transport: transport).document(
        from: response, isLocal: url.scheme == "file")
      return .document(FetchedDocument(document: document, body: response.body))
    } catch {
      throw LoadFailure(loadingError: error)
    }
  }

  /// The document made to show an image of `type`, from `ImageDocument`'s response for it.
  /// The document's type is the image's, as HTML says.
  private func imageResource(
    _ response: TransportResponse, type: MIMEType, isLocal: Bool, loader: DocumentLoader
  ) throws(LoadFailure) -> FetchedResource {
    do {
      var document = try loader.document(from: response, isLocal: isLocal)
      document.mimeType = type
      return .document(
        FetchedDocument(document: document, body: response.body, headers: response.headers))
    } catch {
      throw LoadFailure(loadingError: error)
    }
  }
}
