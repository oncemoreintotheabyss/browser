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

  /// The document at `url`. A response that is not a document is a
  /// failure here; a navigation uses ``resource(at:)`` to download it.
  @concurrent
  func document(at url: WebURL) async throws(LoadFailure) -> LoadedDocument {
    switch try await resource(at: url) {
    case .document(let document):
      return document
    case .file(_, let reason):
      throw LoadFailure(loadingError: reason)
    }
  }

  /// The document at `url`, or the response itself when it is of a type
  /// that is not shown.
  @concurrent
  func resource(at url: WebURL) async throws(LoadFailure) -> FetchedResource {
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
      return .document(
        try TimingLog.measure("Parse of \(url.serialized)") {
          () throws(LoadingError) -> LoadedDocument in
          try loader.document(from: response, isLocal: url.scheme == "file")
        })
    } catch .unsupportedMIMEType(let type) {
      return .file(response, notShownBecause: .unsupportedMIMEType(type))
    } catch {
      throw LoadFailure(loadingError: error)
    }
  }
}
