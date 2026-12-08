import DocumentLoader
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
    (transport as? FetchTransport)?.fetcher ?? TransportSubresourceFetcher(transport: transport)
  }

  @concurrent
  func document(at url: WebURL) async throws(LoadFailure) -> LoadedDocument {
    try await fetchedDocument(at: url).document
  }

  /// The document with the bytes it was parsed from.
  @concurrent
  func fetchedDocument(at url: WebURL) async throws(LoadFailure) -> FetchedDocument {
    let loader = DocumentLoader(transport: transport)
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
    do {
      let document = try TimingLog.measure("Parse of \(url.serialized)") {
        () throws(LoadingError) -> LoadedDocument in
        try loader.document(from: response, isLocal: url.scheme == "file")
      }
      return FetchedDocument(document: document, body: response.body)
    } catch {
      throw LoadFailure(loadingError: error)
    }
  }
}
