import Fetch
import Synchronization
import Testing

@testable import ProxyCredentials

/// The browser's answer to a proxy's 407: a saved password first, then the user, and a
/// password saved only once the proxy has taken it.
@Suite struct PromptingProxyCredentialProviderTests {
  static let proxy = ProxyServer(host: "proxy.test", port: 3128)
  static let alice = ProxyCredential(user: "alice", password: "secret")
  static let challenges = [
    AuthenticationChallenge(scheme: "Basic", parameters: ["realm": "Office"])
  ]

  /// Answers every sign-in with `answer`, recording what it was shown.
  final class User: Sendable {
    let answer: ProxySignIn?
    let shown = Mutex<[ProxySignInRequest]>([])

    init(answer: ProxySignIn?) {
      self.answer = answer
    }

    func prompt(_ request: ProxySignInRequest) async -> ProxySignIn? {
      shown.withLock { $0.append(request) }
      try? await Task.sleep(for: .milliseconds(20))
      return answer
    }

    var requests: [ProxySignInRequest] { shown.withLock { $0 } }
  }

  static func provider(store: InMemoryProxyPasswords, user: User)
    -> PromptingProxyCredentialProvider
  {
    PromptingProxyCredentialProvider(store: store) { await user.prompt($0) }
  }

  @Test func aSavedPasswordIsSentWithoutAsking() async {
    let store = InMemoryProxyPasswords()
    await store.save(Self.alice, for: Self.proxy, realm: "Office")
    let user = User(answer: nil)
    let provider = Self.provider(store: store, user: user)

    let credential = await provider.credential(
      for: Self.proxy, challenges: Self.challenges, rejected: nil)

    #expect(credential == Self.alice)
    #expect(user.requests.isEmpty)
  }

  @Test func withNoSavedPasswordTheUserIsAskedForTheProxyAndRealm() async {
    let user = User(answer: ProxySignIn(credential: Self.alice, save: false))
    let provider = Self.provider(store: InMemoryProxyPasswords(), user: user)

    let credential = await provider.credential(
      for: Self.proxy, challenges: Self.challenges, rejected: nil)

    #expect(credential == Self.alice)
    #expect(user.requests.map(\.proxy) == [Self.proxy])
    #expect(user.requests.map(\.realm) == ["Office"])
  }

  @Test func theRealmIsThatOfTheChallengeFetchAnswers() async {
    let user = User(answer: ProxySignIn(credential: Self.alice, save: false))
    let provider = Self.provider(store: InMemoryProxyPasswords(), user: user)
    let challenges = [
      AuthenticationChallenge(scheme: "Basic", parameters: ["realm": "Basic office"]),
      AuthenticationChallenge(scheme: "Digest", parameters: ["realm": "Office", "nonce": "n"]),
    ]

    _ = await provider.credential(for: Self.proxy, challenges: challenges, rejected: nil)

    #expect(user.requests.map(\.realm) == ["Office"])
  }

  @Test func aPasswordTheUserChoseToSaveIsSavedOnceTheProxyTakesIt() async {
    let store = InMemoryProxyPasswords()
    let user = User(answer: ProxySignIn(credential: Self.alice, save: true))
    let provider = Self.provider(store: store, user: user)
    _ = await provider.credential(for: Self.proxy, challenges: Self.challenges, rejected: nil)
    #expect(await store.password(for: Self.proxy, realm: "Office") == nil)

    await provider.accept(Self.alice, for: Self.proxy)

    #expect(await store.password(for: Self.proxy, realm: "Office") == Self.alice)
  }

  @Test func aPasswordTheUserDidNotChooseToSaveIsNotSaved() async {
    let store = InMemoryProxyPasswords()
    let user = User(answer: ProxySignIn(credential: Self.alice, save: false))
    let provider = Self.provider(store: store, user: user)
    _ = await provider.credential(for: Self.proxy, challenges: Self.challenges, rejected: nil)

    await provider.accept(Self.alice, for: Self.proxy)

    #expect(await store.password(for: Self.proxy, realm: "Office") == nil)
  }

  @Test func aRefusedSavedPasswordSendsTheUserToTheSignInWithTheirName() async {
    let store = InMemoryProxyPasswords()
    await store.save(Self.alice, for: Self.proxy, realm: "Office")
    let user = User(answer: nil)
    let provider = Self.provider(store: store, user: user)

    let credential = await provider.credential(
      for: Self.proxy, challenges: Self.challenges, rejected: Self.alice)

    #expect(credential == nil)
    #expect(user.requests.map(\.rejectedUser) == ["alice"])
  }

  @Test func requestsThatMeetTheSameProxyAtOnceShareOneSignIn() async {
    let user = User(answer: ProxySignIn(credential: Self.alice, save: false))
    let provider = Self.provider(store: InMemoryProxyPasswords(), user: user)

    async let first = provider.credential(
      for: Self.proxy, challenges: Self.challenges, rejected: nil)
    async let second = provider.credential(
      for: Self.proxy, challenges: Self.challenges, rejected: nil)

    #expect(await [first, second] == [Self.alice, Self.alice])
    #expect(user.requests.count == 1)
  }
}
