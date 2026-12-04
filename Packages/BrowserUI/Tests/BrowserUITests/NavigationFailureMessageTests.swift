import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

struct NavigationFailureMessageTests {
  static let url = URL(string: "https://example.invalid/page")

  @Test(arguments: [
    (NavigationFailure.Reason.cannotConnectToHost, "Can't Connect to the Server"),
    (.cannotFindHost, "Can't Find the Server"),
    (.noNetwork, "You're Not Connected to the Internet"),
    (.other, "Can't Open the Page"),
    (.timedOut, "The Server Took Too Long to Respond"),
    (.tlsFailure, "Can't Establish a Secure Connection"),
  ])
  func `each reason has its own headline`(reason: NavigationFailure.Reason, headline: String) {
    let failure = NavigationFailure(reason: reason, url: Self.url, description: "")

    #expect(NavigationFailureMessage(failure: failure).headline == headline)
  }

  @Test
  func `the explanation names the host when there is one`() {
    let failure = NavigationFailure(reason: .cannotFindHost, url: Self.url, description: "")

    let explanation = NavigationFailureMessage(failure: failure).explanation

    #expect(
      explanation
        == "No server named “example.invalid” could be found. Check the address for typing mistakes."
    )
  }

  @Test
  func `the explanation falls back to "the server" when the URL has no host`() {
    let failure = NavigationFailure(reason: .timedOut, url: nil, description: "")

    let explanation = NavigationFailureMessage(failure: failure).explanation

    #expect(
      explanation
        == "The server did not answer in time. It may be busy, or your connection may be slow.")
  }

  @Test
  func `an unclassified failure is explained by the engine's description`() {
    let failure = NavigationFailure(
      reason: .other, url: Self.url, description: "Frame load interrupted")

    #expect(NavigationFailureMessage(failure: failure).explanation == "Frame load interrupted")
  }

  @Test
  func `an unclassified failure with no description still has an explanation`() {
    let failure = NavigationFailure(reason: .other, url: Self.url, description: "")

    #expect(
      NavigationFailureMessage(failure: failure).explanation
        == "Something went wrong while loading this page.")
  }
}
