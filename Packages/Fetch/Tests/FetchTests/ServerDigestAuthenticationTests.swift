import Testing
import WebURL

@testable import Fetch

/// A server that challenges with Digest (RFC 7616) gets a hash of the credential, not the
/// password; the authentication entry counts the nonce on each later request, and a nonce
/// the server calls stale gets a new hash without asking the user again.
@Suite struct ServerDigestAuthenticationTests {
  typealias Shared = ServerAuthenticationTests

  static func request(_ path: String = "/private/page?a=1") throws -> Request {
    let url = try #require(WebURL("http://digest.test\(path)"))
    var request = Request(url: url)
    request.client = Shared.window(url)
    request.mode = .sameOrigin
    return request
  }

  @Test func digestIsChosenOverBasicAndAnsweredWithAHash() async throws {
    let server = DigestServer()
    let provider = Shared.Provider([Shared.good])
    let response = await Fetcher(network: server, serverCredentials: provider)
      .fetch(try Self.request())

    let answer = try #require(server.authorizations.last ?? nil)
    #expect(response.status == 200)
    #expect(answer.hasPrefix("Digest username=\"user\", realm=\"digest\", "))
    #expect(answer.contains("uri=\"/private/page?a=1\""))
    #expect(answer.contains("algorithm=SHA-256, nonce=\"first-nonce\", nc=00000001"))
    #expect(answer.contains("opaque=\"opaque-value\""))
    #expect(!answer.contains("password"))
  }

  @Test func theEntryCountsTheNonceAgain() async throws {
    let server = DigestServer()
    let provider = Shared.Provider([Shared.good])
    let fetcher = Fetcher(network: server, serverCredentials: provider)
    _ = await fetcher.fetch(try Self.request())

    let response = await fetcher.fetch(try Self.request("/private/other"))

    let answer = try #require(server.authorizations.last ?? nil)
    #expect(response.status == 200)
    #expect(answer.contains("uri=\"/private/other\""))
    #expect(answer.contains("nc=00000002"))
    #expect(provider.askedCount == 1)
  }

  @Test func aStaleNonceIsAnsweredAgainWithoutAsking() async throws {
    let server = DigestServer(isNonceStale: true)
    let provider = Shared.Provider([Shared.good])
    let response = await Fetcher(network: server, serverCredentials: provider)
      .fetch(try Self.request())

    let answer = try #require(server.authorizations.last ?? nil)
    #expect(response.status == 200)
    #expect(answer.contains("nonce=\"second-nonce\", nc=00000001"))
    #expect(provider.askedCount == 1)
  }
}
