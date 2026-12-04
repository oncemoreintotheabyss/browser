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

  @concurrent
  func document(at url: WebURL) async throws(LoadFailure) -> LoadedDocument {
    let loader = DocumentLoader(transport: transport)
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
      return try loader.document(from: response, isLocal: url.scheme == "file")
    } catch {
      throw LoadFailure(loadingError: error)
    }
  }
}
