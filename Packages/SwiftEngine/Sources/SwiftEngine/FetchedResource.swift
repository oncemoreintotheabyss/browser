import DocumentLoader

/// What a navigation fetched: a document to show, or a response this
/// engine saves as a download instead, and why.
enum FetchedResource: Sendable {
  /// Why a response is saved rather than shown.
  enum Reason: Sendable {
    /// The loader cannot show it (it is not HTML).
    case unsupported(LoadingError)

    /// The server marked it as an attachment.
    case attachment
  }

  case document(FetchedDocument)
  case file(TransportResponse, notShownBecause: Reason)
}
