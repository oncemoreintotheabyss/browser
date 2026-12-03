import EngineInterface
import Foundation
import Testing
import WebKit

@testable import WebKitEngine

struct WebKitNavigationFailureTests {
  static let failingURL = URL(filePath: "/nowhere/missing.html")

  @Test(arguments: [
    (URLError.Code.cancelled, NavigationFailure.Reason.cancelled),
    (.cannotConnectToHost, .cannotConnectToHost),
    (.networkConnectionLost, .cannotConnectToHost),
    (.cannotFindHost, .cannotFindHost),
    (.dnsLookupFailed, .cannotFindHost),
    (.dataNotAllowed, .noNetwork),
    (.internationalRoamingOff, .noNetwork),
    (.notConnectedToInternet, .noNetwork),
    (.timedOut, .timedOut),
    (.clientCertificateRejected, .tlsFailure),
    (.clientCertificateRequired, .tlsFailure),
    (.secureConnectionFailed, .tlsFailure),
    (.serverCertificateHasBadDate, .tlsFailure),
    (.serverCertificateHasUnknownRoot, .tlsFailure),
    (.serverCertificateNotYetValid, .tlsFailure),
    (.serverCertificateUntrusted, .tlsFailure),
    (.badServerResponse, .other),
    (.fileDoesNotExist, .other),
  ])
  func `a failed provisional navigation is classified by its URL error code`(
    code: URLError.Code,
    expected: NavigationFailure.Reason
  ) {
    let loadingError = URLError(code, userInfo: [NSURLErrorFailingURLErrorKey: Self.failingURL])
    let error = WebPage.NavigationError.failedProvisionalNavigation(loadingError)

    let failure = WebKitNavigationFailure(error: error).navigationFailure

    #expect(failure.reason == expected)
    #expect(failure.url == Self.failingURL)
  }

  @Test
  func `a URL error thrown on its own is classified the same way`() {
    let error = URLError(.timedOut, userInfo: [NSURLErrorFailingURLErrorKey: Self.failingURL])

    let failure = WebKitNavigationFailure(error: error).navigationFailure

    #expect(failure.reason == .timedOut)
    #expect(failure.url == Self.failingURL)
  }

  @Test
  func `an error from outside the URL loading system is other, with its description`() {
    let loadingError = NSError(
      domain: "WebKitErrorDomain",
      code: 103,
      userInfo: [
        NSLocalizedDescriptionKey: "Not allowed to use restricted network port",
        NSURLErrorFailingURLErrorKey: Self.failingURL,
      ]
    )
    let error = WebPage.NavigationError.failedProvisionalNavigation(loadingError)

    let failure = WebKitNavigationFailure(error: error).navigationFailure

    #expect(failure.reason == .other)
    #expect(failure.url == Self.failingURL)
    #expect(failure.description == "Not allowed to use restricted network port")
  }

  @Test(arguments: [
    WebPage.NavigationError.invalidURL,
    WebPage.NavigationError.pageClosed,
    WebPage.NavigationError.webContentProcessTerminated,
  ])
  func `navigation errors of WebKit's own are other, with a description`(
    error: WebPage.NavigationError
  ) {
    let failure = WebKitNavigationFailure(error: error).navigationFailure

    #expect(failure.reason == .other)
    #expect(failure.url == nil)
    #expect(!failure.description.isEmpty)
  }
}
