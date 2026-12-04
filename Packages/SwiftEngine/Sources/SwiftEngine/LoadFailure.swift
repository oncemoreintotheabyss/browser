import DocumentLoader
import EngineInterface
import Fetch
import Foundation

/// Why a document could not be loaded, sorted into the reasons the app tells
/// apart. It becomes a `NavigationFailure` once the page adds the URL.
struct LoadFailure: Error, Equatable {
  let reason: NavigationFailure.Reason
  let description: String

  init(reason: NavigationFailure.Reason, description: String) {
    self.reason = reason
    self.description = description
  }

  /// The loader's own errors are all `other`: none of them is one the app
  /// acts on differently.
  init(loadingError: LoadingError) {
    self.init(reason: .other, description: loadingError.message)
  }

  /// A transport's error, sorted by its kind: Fetch's `NetworkError` (what
  /// `FetchTransport` throws), or a `URLError` from another transport.
  init(transportError error: any Error) {
    if let networkError = error as? NetworkError {
      self.init(reason: Self.reason(for: networkError.kind), description: networkError.message)
      return
    }
    let reason = (error as? URLError).map { Self.reason(for: $0.code) } ?? .other
    self.init(reason: reason, description: error.localizedDescription)
  }

  /// The failure the page reports for a navigation to `url`.
  func navigationFailure(url: URL?) -> NavigationFailure {
    NavigationFailure(reason: reason, url: url, description: description)
  }

  /// A refused request, an unreadable response, and a missing file are
  /// `other`; a connection lost midway counts as one that could not be made.
  private static func reason(for kind: NetworkError.Kind) -> NavigationFailure.Reason {
    switch kind {
    case .blocked, .badServerResponse, .fileNotFound, .other: .other
    case .cancelled: .cancelled
    case .cannotConnect, .connectionLost: .cannotConnectToHost
    case .cannotFindHost: .cannotFindHost
    case .notConnectedToInternet: .noNetwork
    case .secureConnectionFailed: .tlsFailure
    case .timedOut: .timedOut
    }
  }

  private static func reason(for code: URLError.Code) -> NavigationFailure.Reason {
    switch code {
    case .cancelled: .cancelled
    case .cannotConnectToHost, .networkConnectionLost: .cannotConnectToHost
    case .cannotFindHost, .dnsLookupFailed: .cannotFindHost
    case .notConnectedToInternet: .noNetwork
    case .timedOut: .timedOut
    case .clientCertificateRejected, .clientCertificateRequired, .secureConnectionFailed,
      .serverCertificateHasBadDate, .serverCertificateHasUnknownRoot,
      .serverCertificateNotYetValid, .serverCertificateUntrusted:
      .tlsFailure
    default: .other
    }
  }
}
