import DocumentLoader
import EngineInterface
import Foundation
import Testing
import WebURL

@testable import SwiftEngine

@Suite struct DocumentFetcherTests {
  private let fetcher = DocumentFetcher(transport: FixtureTransport())

  @Test func fetchesAPageOverTheTransport() async throws {
    let document = try await fetcher.document(at: FixtureTransport.url("second.html"))
    #expect(document.url == FixtureTransport.url("second.html"))
  }

  @Test func readsAFileFromDisk() async throws {
    let url = try #require(WebURL(Fixtures.page("second.html").absoluteString))
    let document = try await fetcher.document(at: url)
    #expect(document.url == url)
  }

  @Test func aTransportErrorKeepsItsKind() async {
    let failure = await #expect(throws: LoadFailure.self) {
      try await fetcher.document(at: FixtureTransport.url("missing.html"))
    }
    #expect(failure?.reason == .cannotFindHost)
  }

  @Test func aMissingFileIsAnotherFailure() async throws {
    let url = try #require(WebURL(Fixtures.page("missing.html").absoluteString))
    let failure = await #expect(throws: LoadFailure.self) {
      try await fetcher.document(at: url)
    }
    #expect(failure?.reason == .other)
    #expect(failure?.description.hasPrefix("cannot read") == true)
  }

  @Test func aResponseThatIsNotHTMLIsAnotherFailure() async throws {
    let failure = await #expect(throws: LoadFailure.self) {
      try await fetcher.document(at: FixtureTransport.url("plain.txt"))
    }
    #expect(failure == LoadFailure(reason: .other, description: "text/plain is not HTML"))
  }

  @Test(arguments: [
    (URLError.Code.cannotFindHost, NavigationFailure.Reason.cannotFindHost),
    (.dnsLookupFailed, .cannotFindHost),
    (.cannotConnectToHost, .cannotConnectToHost),
    (.networkConnectionLost, .cannotConnectToHost),
    (.notConnectedToInternet, .noNetwork),
    (.timedOut, .timedOut),
    (.secureConnectionFailed, .tlsFailure),
    (.serverCertificateUntrusted, .tlsFailure),
    (.serverCertificateHasBadDate, .tlsFailure),
    (.cancelled, .cancelled),
    (.badServerResponse, .other),
  ])
  func urlErrorsAreSorted(code: URLError.Code, reason: NavigationFailure.Reason) {
    #expect(LoadFailure(transportError: URLError(code)).reason == reason)
  }

  @Test func otherSchemesAreNotLoaded() async throws {
    let failure = await #expect(throws: LoadFailure.self) {
      try await fetcher.document(at: WebURL("ftp://example.test/file.html")!)
    }
    #expect(failure == LoadFailure(reason: .other, description: "cannot load ftp: URLs"))
  }
}
