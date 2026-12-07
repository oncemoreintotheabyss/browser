import DocumentLoader

/// What a navigation fetched: a document to show, or a response of a type
/// this engine cannot show, which it saves as a download, with the
/// loader's reason for not showing it.
enum FetchedResource: Sendable {
  case document(FetchedDocument)
  case file(TransportResponse, notShownBecause: LoadingError)
}
