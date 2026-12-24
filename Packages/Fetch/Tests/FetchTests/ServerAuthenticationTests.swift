import Synchronization
import Testing
import WPTPageFetching
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// A server that answers 401 gets the request again with `Authorization`, from credentials the
/// provider prompts for, from the URL, or from an authentication entry (Fetch,
/// HTTP-network-or-cache fetch: the `Authorization` steps under includeCredentials, and the 401
/// steps). Against wptserve's `fetch/api/resources/authentication.py`, which accepts
/// `user:password` with Basic and otherwise answers 401 with a Basic challenge.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct ServerAuthenticationTests {
  static let good = ServerCredential(user: "user", password: "password")
  static let bad = ServerCredential(user: "user", password: "wrong")

  /// Answers with the credentials it holds, in turn, then nil; records what it was asked.
  final class Provider: ServerCredentialProvider {
    private let answers: Mutex<[ServerCredential]>
    let asked = Mutex<[(realm: String?, rejected: ServerCredential?)]>([])
    let accepted = Mutex<[ServerCredential]>([])

    init(_ answers: [ServerCredential]) {
      self.answers = Mutex(answers)
    }

    var askedCount: Int { asked.withLock { $0.count } }

    func credential(
      for url: WebURL, challenges: [AuthenticationChallenge], rejected: ServerCredential?
    ) async -> ServerCredential? {
      asked.withLock { $0.append((challenges.first?.realm, rejected)) }
      return answers.withLock { $0.isEmpty ? nil : $0.removeFirst() }
    }

    func accept(_ credential: ServerCredential, for origin: WebURL.Origin) async {
      accepted.withLock { $0.append(credential) }
    }
  }

  static func fetcher(_ provider: Provider) throws -> Fetcher {
    let network = try #require(WPTServer.current).network()
    return Fetcher(network: network, serverCredentials: provider)
  }

  /// A same-origin request from a window (or `client`) to `authentication.py`, with
  /// `userInfo@` in its URL when given.
  static func request(userInfo: String? = nil, from client: RequestClient? = nil) throws
    -> Request
  {
    let server = try #require(WPTServer.current)
    let port = try #require(server.ports["http"]?.first)
    let authority = [userInfo, "\(server.browserHost):\(port)"].compactMap(\.self)
      .joined(separator: "@")
    let url = try #require(
      WebURL("http://\(authority)/fetch/api/resources/authentication.py"))
    var request = Request(url: url)
    request.client = client ?? Self.window(url)
    request.mode = .sameOrigin
    return request
  }

  static func window(_ url: WebURL) -> RequestClient {
    RequestClient(creationURL: url, origin: url.origin, topLevelOrigin: url.origin)
  }

  static func body(_ response: Response) async -> String {
    String(decoding: (try? await response.body?.allBytes()) ?? [], as: UTF8.self)
  }

  @Test func aPromptedCredentialAnswersTheChallenge() async throws {
    let provider = Provider([Self.good])
    let response = try await Self.fetcher(provider).fetch(try Self.request())

    #expect(response.status == 200)
    #expect(await Self.body(response) == "Authentication done")
    #expect(provider.asked.withLock { $0.map(\.realm) } == ["test"])
  }

  @Test func aRejectedCredentialIsPromptedForAgain() async throws {
    let provider = Provider([Self.bad, Self.good])
    let response = try await Self.fetcher(provider).fetch(try Self.request())

    #expect(response.status == 200)
    #expect(provider.asked.withLock { $0.map(\.rejected) } == [nil, Self.bad])
  }

  @Test func aProviderThatGivesUpLeavesThe401() async throws {
    let provider = Provider([])
    let response = try await Self.fetcher(provider).fetch(try Self.request())

    #expect(response.status == 401)
    #expect(provider.askedCount == 1)
  }

  @Test func theEntryIsSentWithLaterRequestsWithoutAsking() async throws {
    let provider = Provider([Self.good])
    let fetcher = try Self.fetcher(provider)
    _ = await fetcher.fetch(try Self.request())
    let response = await fetcher.fetch(try Self.request())

    #expect(response.status == 200)
    #expect(provider.askedCount == 1)
  }

  @Test func theProviderIsToldOnceWhenACredentialGetsThrough() async throws {
    let provider = Provider([Self.good])
    let fetcher = try Self.fetcher(provider)
    _ = await fetcher.fetch(try Self.request())
    _ = await fetcher.fetch(try Self.request())
    for _ in 0..<500 where provider.accepted.withLock({ $0.isEmpty }) {
      try await Task.sleep(for: .milliseconds(10))
    }

    #expect(provider.accepted.withLock { $0 } == [Self.good])
  }

  @Test func urlCredentialsAnswerTheChallengeWhenTheFlagIsSet() async throws {
    let provider = Provider([])
    var request = try Self.request(userInfo: "user:password")
    request.usesURLCredentials = true
    let response = try await Self.fetcher(provider).fetch(request)

    #expect(response.status == 200)
    #expect(provider.askedCount == 0)
  }

  @Test func urlCredentialsWithoutTheFlagArePromptedFor() async throws {
    let provider = Provider([Self.good])
    let response = try await Self.fetcher(provider).fetch(
      try Self.request(userInfo: "user:wrong"))

    #expect(response.status == 200)
    #expect(provider.askedCount == 1)
  }

  @Test func aNavigationPromptsInItsNavigable() async throws {
    let provider = Provider([Self.good])
    let url = try Self.request().currentURL
    let response = try await Self.fetcher(provider).fetch(.navigation(to: url))

    #expect(response.status == 200)
    #expect(provider.askedCount == 1)
  }

  @Test func aWorkerCannotPrompt() async throws {
    let provider = Provider([Self.good])
    let server = try #require(WPTServer.current)
    var worker = Self.window(try server.url("http", path: "/"))
    worker.isWindow = false
    let response = try await Self.fetcher(provider).fetch(try Self.request(from: worker))

    #expect(response.status == 401)
    #expect(provider.askedCount == 0)
  }

  @Test func aCORSResponseIsNotPromptedFor() async throws {
    let provider = Provider([Self.good])
    let server = try #require(WPTServer.current)
    var request = try Self.request()
    let remote = try server.url("http", subdomain: "www1", path: "/")
    request.client = Self.window(remote)
    request.origin = .origin(remote.origin)
    request.mode = .cors
    request.credentialsMode = .include
    let response = try await Self.fetcher(provider).fetch(request)

    #expect(response.isNetworkError || response.status == 401)
    #expect(provider.askedCount == 0)
  }
}
