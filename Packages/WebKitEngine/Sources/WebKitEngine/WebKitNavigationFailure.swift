import EngineInterface
import Foundation
import WebKit

/// Translates an error thrown by one of `WebPage`'s navigation sequences into
/// the engine-neutral ``NavigationFailure``.
struct WebKitNavigationFailure {
  let error: any Error

  /// Whether the navigation was stopped by its own policy decision, as when
  /// a response is downloaded instead of shown: `WebKitErrorDomain` 102,
  /// "Frame load interrupted", which the SDK names in no Swift type.
  var isInterruptedByPolicy: Bool {
    let underlying: any Error
    if case WebPage.NavigationError.failedProvisionalNavigation(let loadingError) = error {
      underlying = loadingError
    } else {
      underlying = error
    }
    let bridged = underlying as NSError
    return bridged.domain == "WebKitErrorDomain" && bridged.code == 102
  }

  var navigationFailure: NavigationFailure {
    switch error {
    case WebPage.NavigationError.failedProvisionalNavigation(let underlyingError):
      Self.failure(fromLoadingError: underlyingError)
    case WebPage.NavigationError.invalidURL:
      NavigationFailure(reason: .other, url: nil, description: "The address is not valid.")
    case WebPage.NavigationError.pageClosed:
      NavigationFailure(reason: .other, url: nil, description: "The page was closed.")
    case WebPage.NavigationError.webContentProcessTerminated:
      NavigationFailure(reason: .other, url: nil, description: "The page stopped unexpectedly.")
    default:
      Self.failure(fromLoadingError: error)
    }
  }

  /// WebKit reports loading errors as `NSError`s, mostly in the URL loading
  /// system's domain, with the failing URL in the user info.
  private static func failure(fromLoadingError loadingError: any Error) -> NavigationFailure {
    let bridgedError = loadingError as NSError
    let reason = (loadingError as? URLError).map { reason(for: $0.code) } ?? .other
    let url = bridgedError.userInfo[NSURLErrorFailingURLErrorKey] as? URL

    return NavigationFailure(
      reason: reason, url: url, description: bridgedError.localizedDescription)
  }

  private static func reason(for code: URLError.Code) -> NavigationFailure.Reason {
    switch code {
    case .cancelled:
      .cancelled
    case .cannotConnectToHost, .networkConnectionLost:
      .cannotConnectToHost
    case .cannotFindHost, .dnsLookupFailed:
      .cannotFindHost
    case .dataNotAllowed, .internationalRoamingOff, .notConnectedToInternet:
      .noNetwork
    case .timedOut:
      .timedOut
    case .clientCertificateRejected, .clientCertificateRequired, .secureConnectionFailed,
      .serverCertificateHasBadDate, .serverCertificateHasUnknownRoot,
      .serverCertificateNotYetValid, .serverCertificateUntrusted:
      .tlsFailure
    default:
      .other
    }
  }
}
