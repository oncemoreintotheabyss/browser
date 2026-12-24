import Foundation
import ScriptEngineInterface
import Testing
import WPTPageFetching

@testable import FetchTestSupport

/// A test page's request from a frame's document goes out with that document as its client:
/// its URL is the referrer, under its own referrer policy, not the page's (#2411).
@MainActor
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTPageFetcherClientTests {
  static let page = "http://web-platform.test:8000/referrer-policy/page.html"
  static let frame = "http://web-platform.test:8000/common/security-features/frame.html?secret"
  static let echo = "http://www1.web-platform.test:8000/common/security-features/subresource/xhr.py"

  static func response(client: ResourceClient?) async throws -> ResourceResponse? {
    let server = try #require(WPTServer.current)
    let fetcher = try WPTPageFetcher(
      pageURL: page, server: server, wptFolder: Fixtures.suites.appending(path: "wpt"))
    let request = ResourceRequest(url: echo, client: client)
    return await withCheckedContinuation { continuation in
      fetcher.fetch(request) { continuation.resume(returning: $0) }
    }
  }

  static func referer(client: ResourceClient?) async throws -> String? {
    let response = try await response(client: client)
    let body = try #require(response?.body)
    let echoed = try JSONSerialization.jsonObject(with: Data(body)) as? [String: Any]
    let headers = echoed?["headers"] as? [String: Any]
    return headers?["referer"] as? String
  }

  @Test func aRequestFromThePageHasThePageAsItsReferrerUnderItsPolicy() async throws {
    // The page has no policy, so the default strips a cross-origin referrer to its origin.
    let page = ResourceClient(url: Self.page, referrerPolicy: "unsafe-url")

    #expect(try await Self.referer(client: nil) == "http://web-platform.test:8000/")
    #expect(try await Self.referer(client: page) == "http://web-platform.test:8000/")
  }

  @Test func aRequestFromAFramesDocumentHasItsURLAndItsPolicy() async throws {
    let unsafe = ResourceClient(url: Self.frame, referrerPolicy: "unsafe-url")
    let origin = ResourceClient(url: Self.frame, referrerPolicy: "origin")

    #expect(try await Self.referer(client: unsafe) == Self.frame)
    #expect(try await Self.referer(client: origin) == "http://web-platform.test:8000/")
  }

  @Test func theAnswerCarriesTheReferrerTheRequestWentOutWith() async throws {
    let unsafe = ResourceClient(url: Self.frame, referrerPolicy: "unsafe-url")
    let none = ResourceClient(url: Self.frame, referrerPolicy: "no-referrer")

    #expect(try await Self.response(client: unsafe)?.requestReferrer == Self.frame)
    #expect(try await Self.response(client: none)?.requestReferrer == nil)
  }

  @Test func aSrcdocDocumentsReferrerIsItsAncestorsURL() async throws {
    let srcdoc = ResourceClient(
      url: "about:srcdoc", referrerPolicy: "unsafe-url", srcdocAncestorURL: Self.frame)

    #expect(try await Self.referer(client: srcdoc) == Self.frame)
  }
}
