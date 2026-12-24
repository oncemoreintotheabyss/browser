import Synchronization
import Testing

@testable import Fetch
@testable import FetchTestSupport

/// A forward proxy that answers 407 Proxy Authentication Required gets the request again with
/// `Proxy-Authorization`, with credentials from the provider Fetch is given (Fetch,
/// HTTP-network-or-cache fetch, the 407 steps; RFC 9110 section 11.7; Basic, RFC 7617).
@Suite struct ProxyAuthenticationTests {
  static let proxy = ProxyServer(host: "proxy.test", port: 3128)
  static let alice = ProxyCredential(user: "alice", password: "secret")
  /// `alice:secret` in base64.
  static let aliceAuthorization = "Proxy-Authorization: Basic YWxpY2U6c2VjcmV0\r\n"

  /// Answers with the credentials it holds, in turn, then nil; records what it was asked.
  /// Takes `acceptDelay` to note an accepted credential, as a slow Keychain would.
  final class Provider: ProxyCredentialProvider {
    private let answers: Mutex<[ProxyCredential]>
    private let acceptDelay: Duration
    let asked = Mutex<[ProxyCredential?]>([])
    let accepted = Mutex<[ProxyCredential]>([])

    init(_ answers: [ProxyCredential], acceptDelay: Duration = .zero) {
      self.answers = Mutex(answers)
      self.acceptDelay = acceptDelay
    }

    /// The accepted credentials, once there are `count` of them, or after five seconds.
    func accepted(count: Int) async throws -> [ProxyCredential] {
      for _ in 0..<500 where accepted.withLock({ $0.count }) < count {
        try await Task.sleep(for: .milliseconds(10))
      }
      return accepted.withLock { $0 }
    }

    func credential(
      for proxy: ProxyServer, challenges: [AuthenticationChallenge], rejected: ProxyCredential?
    ) async -> ProxyCredential? {
      asked.withLock { $0.append(rejected) }
      return answers.withLock { $0.isEmpty ? nil : $0.removeFirst() }
    }

    func accept(_ credential: ProxyCredential, for proxy: ProxyServer) async {
      try? await Task.sleep(for: acceptDelay)
      accepted.withLock { $0.append(credential) }
    }
  }

  static func respond(_ name: String) throws -> ScriptedTransport.Turn {
    .respond(try HTTP1Feed.bytes(name))
  }

  static func client(
    _ turns: [ScriptedTransport.Turn], provider: Provider, forwardProxy: ProxyServer? = proxy
  ) -> (client: HTTP1Client, connector: ScriptedConnector) {
    let connector = ScriptedConnector([turns], forwardProxy: forwardProxy)
    let authentication = ProxyAuthentication(provider: provider)
    return (HTTP1Client(connector: connector, proxyAuthentication: authentication), connector)
  }

  static func sent(_ connector: ScriptedConnector) -> [String] {
    (connector.transports.first?.sent ?? []).map { String(decoding: $0, as: UTF8.self) }
  }

  @Test func theRequestIsSentAgainWithTheProvidersCredential() async throws {
    let provider = Provider([Self.alice])
    let (client, connector) = Self.client(
      [try Self.respond("proxy-authentication-required"), try Self.respond("content-length")],
      provider: provider)

    let response = try await client.send(HTTP1ClientTests.request())

    #expect(response.status == 200)
    #expect(Self.sent(connector).map { $0.contains(Self.aliceAuthorization) } == [false, true])
    #expect(try await provider.accepted(count: 1) == [Self.alice])
  }

  @Test(.timeLimit(.minutes(1)))
  func theResponseDoesNotWaitForTheProviderToNoteTheCredential() async throws {
    let provider = Provider([Self.alice], acceptDelay: .seconds(120))
    let (client, _) = Self.client(
      [try Self.respond("proxy-authentication-required"), try Self.respond("content-length")],
      provider: provider)

    let response = try await client.send(HTTP1ClientTests.request())

    #expect(response.status == 200)
    #expect(provider.accepted.withLock { $0.isEmpty })
  }

  @Test func theNextRequestCarriesTheCredentialWithoutAsking() async throws {
    let provider = Provider([Self.alice])
    let (client, connector) = Self.client(
      [
        try Self.respond("proxy-authentication-required"), try Self.respond("content-length"),
        try Self.respond("content-length"),
      ],
      provider: provider)
    _ = try await client.send(HTTP1ClientTests.request()).body?.allBytes()

    _ = try await client.send(HTTP1ClientTests.request("/next")).body?.allBytes()

    #expect(Self.sent(connector).last?.contains(Self.aliceAuthorization) == true)
    #expect(provider.asked.withLock { $0.count } == 1)
    #expect(try await provider.accepted(count: 2).count == 1)
  }

  @Test func aRefusedCredentialIsHandedBackWhenAskingAgain() async throws {
    let other = ProxyCredential(user: "bob", password: "hunter2")
    let provider = Provider([Self.alice, other])
    let (client, _) = Self.client(
      [
        try Self.respond("proxy-authentication-required"),
        try Self.respond("proxy-authentication-required"), try Self.respond("content-length"),
      ],
      provider: provider)

    let response = try await client.send(HTTP1ClientTests.request())

    #expect(response.status == 200)
    #expect(provider.asked.withLock { $0 } == [nil, Self.alice])
    #expect(try await provider.accepted(count: 1) == [other])
  }

  @Test func whenTheProviderGivesUpThe407IsTheResponse() async throws {
    let provider = Provider([])
    let (client, _) = Self.client(
      [try Self.respond("proxy-authentication-required")], provider: provider)

    let response = try await client.send(HTTP1ClientTests.request())

    #expect(response.status == 407)
    #expect(try await response.body?.allBytes() == Array("denied".utf8))
  }

  @Test func aSchemeOtherThanBasicIsNotAnswered() async throws {
    let provider = Provider([Self.alice])
    let (client, _) = Self.client(
      [try Self.respond("proxy-authentication-negotiate")], provider: provider)

    let response = try await client.send(HTTP1ClientTests.request())

    #expect(response.status == 407)
    #expect(provider.asked.withLock { $0.isEmpty })
  }

  @Test func theNetworkSaysWhichProviderItAsks() {
    let provider = Provider([])

    let network = NetworkFrameworkHTTP(proxyCredentials: provider)

    #expect(network.proxyCredentials as? Provider === provider)
    #expect(NetworkFrameworkHTTP().proxyCredentials == nil)
  }

  @Test func aServersOwn407IsNotAnsweredWithProxyCredentials() async throws {
    let provider = Provider([Self.alice])
    let (client, _) = Self.client(
      [try Self.respond("proxy-authentication-required")], provider: provider, forwardProxy: nil)

    let response = try await client.send(HTTP1ClientTests.request())

    #expect(response.status == 407)
    #expect(provider.asked.withLock { $0.isEmpty })
  }
}
