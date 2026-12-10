import Synchronization
import Testing

@testable import Fetch

/// A forward proxy that challenges with Digest (RFC 7616) gets a hash of the credential, not
/// the password, and a nonce it calls stale gets a new hash without asking the user again.
@Suite struct ProxyDigestAuthenticationTests {
  typealias Shared = ProxyAuthenticationTests

  static func authorizations(_ connector: ScriptedConnector) -> [String?] {
    Shared.sent(connector).map { message in
      message.split(separator: "\r\n").first { $0.hasPrefix("Proxy-Authorization: ") }
        .map { String($0.dropFirst("Proxy-Authorization: ".count)) }
    }
  }

  @Test func aDigestChallengeIsAnsweredWithAHash() async throws {
    let provider = Shared.Provider([Shared.alice])
    let (client, connector) = Shared.client(
      [try Shared.respond("proxy-authentication-digest"), try Shared.respond("content-length")],
      provider: provider)

    let response = try await client.send(HTTP1ClientTests.request())

    let answer = try #require(Self.authorizations(connector).last ?? nil)
    #expect(response.status == 200)
    #expect(answer.hasPrefix("Digest username=\"alice\", realm=\"Office proxy\", "))
    #expect(answer.contains("uri=\"http://scripted.test/\""))
    #expect(answer.contains("algorithm=SHA-256, nonce=\"first-nonce\", nc=00000001"))
    #expect(answer.contains("opaque=\"opaque-value\""))
    #expect(!answer.contains("secret"))
    #expect(try await provider.accepted(count: 1) == [Shared.alice])
  }

  @Test func theNextRequestCountsTheNonceAgain() async throws {
    let provider = Shared.Provider([Shared.alice])
    let (client, connector) = Shared.client(
      [
        try Shared.respond("proxy-authentication-digest"), try Shared.respond("content-length"),
        try Shared.respond("content-length"),
      ],
      provider: provider)
    _ = try await client.send(HTTP1ClientTests.request()).body?.allBytes()

    _ = try await client.send(HTTP1ClientTests.request("/next")).body?.allBytes()

    let answer = try #require(Self.authorizations(connector).last ?? nil)
    #expect(answer.contains("uri=\"http://scripted.test/next\""))
    #expect(answer.contains("nc=00000002"))
    #expect(provider.asked.withLock { $0.count } == 1)
  }

  @Test func aStaleNonceIsAnsweredAgainWithoutAsking() async throws {
    let provider = Shared.Provider([Shared.alice])
    let (client, connector) = Shared.client(
      [
        try Shared.respond("proxy-authentication-digest"),
        try Shared.respond("proxy-authentication-digest-stale"),
        try Shared.respond("content-length"),
      ],
      provider: provider)

    let response = try await client.send(HTTP1ClientTests.request())

    let answer = try #require(Self.authorizations(connector).last ?? nil)
    #expect(response.status == 200)
    #expect(answer.contains("nonce=\"second-nonce\", nc=00000001"))
    #expect(provider.asked.withLock { $0 } == [nil])
  }

  @Test func digestIsChosenOverBasic() async throws {
    let provider = Shared.Provider([Shared.alice])
    let (client, connector) = Shared.client(
      [
        try Shared.respond("proxy-authentication-basic-and-digest"),
        try Shared.respond("content-length"),
      ],
      provider: provider)

    _ = try await client.send(HTTP1ClientTests.request())

    let answer = try #require(Self.authorizations(connector).last ?? nil)
    #expect(answer.hasPrefix("Digest "))
    #expect(answer.contains("algorithm=MD5"))
  }
}
