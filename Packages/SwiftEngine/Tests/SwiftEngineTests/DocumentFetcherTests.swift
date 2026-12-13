import DocumentLoader
import EngineInterface
import Fetch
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

  @Test func aResponseOfATypeNotShownIsAnotherFailure() async throws {
    let failure = await #expect(throws: LoadFailure.self) {
      try await fetcher.document(at: FixtureTransport.url("archive.bin"))
    }
    #expect(
      failure == LoadFailure(reason: .other, description: "application/octet-stream is not HTML"))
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

  @Test(arguments: [
    (NetworkError.Kind.blocked, NavigationFailure.Reason.other),
    (.badServerResponse, .other),
    (.cannotConnect, .cannotConnectToHost),
    (.cannotFindHost, .cannotFindHost),
    (.cancelled, .cancelled),
    (.connectionLost, .cannotConnectToHost),
    (.fileNotFound, .other),
    (.notConnectedToInternet, .noNetwork),
    (.secureConnectionFailed, .tlsFailure),
    (.timedOut, .timedOut),
    (.other, .other),
  ])
  func networkErrorsAreSorted(kind: NetworkError.Kind, reason: NavigationFailure.Reason) {
    let failure = LoadFailure(transportError: NetworkError(kind, "What went wrong"))
    #expect(failure == LoadFailure(reason: reason, description: "What went wrong"))
  }

  @Test func otherSchemesAreNotLoaded() async throws {
    let failure = await #expect(throws: LoadFailure.self) {
      try await fetcher.document(at: WebURL("ftp://example.test/file.html")!)
    }
    #expect(failure == LoadFailure(reason: .other, description: "cannot load ftp: URLs"))
  }
}
