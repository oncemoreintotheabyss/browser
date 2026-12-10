public import Fetch

/// The browser's answer when a proxy asks for a user name and password: the password saved
/// for that proxy and realm, unless the proxy just refused it; else the user's, asked through
/// `prompt`. Requests that meet the same proxy at once share one sign-in. A password the user
/// chose to save is saved only once the proxy has let a request through with it.
public actor PromptingProxyCredentialProvider: ProxyCredentialProvider {
  public typealias Prompt = @Sendable (ProxySignInRequest) async -> ProxySignIn?

  private struct PendingSave {
    var credential: ProxyCredential
    var realm: String?
  }

  private let store: any ProxyPasswordStore
  private let prompt: Prompt
  private var signIns: [ProxyServer: Task<ProxySignIn?, Never>] = [:]
  private var pendingSaves: [ProxyServer: PendingSave] = [:]

  public init(store: any ProxyPasswordStore, prompt: @escaping Prompt) {
    self.store = store
    self.prompt = prompt
  }

  public func credential(
    for proxy: ProxyServer, challenges: [AuthenticationChallenge], rejected: ProxyCredential?
  ) async -> ProxyCredential? {
    let realm = AuthenticationChallenge.strongest(in: challenges)?.realm
    if rejected == nil, let saved = await store.password(for: proxy, realm: realm) {
      return saved
    }
    let request = ProxySignInRequest(proxy: proxy, realm: realm, rejectedUser: rejected?.user)
    guard let signIn = await signIn(request) else { return nil }
    if signIn.save {
      pendingSaves[proxy] = PendingSave(credential: signIn.credential, realm: realm)
    }
    return signIn.credential
  }

  public func accept(_ credential: ProxyCredential, for proxy: ProxyServer) async {
    guard let pending = pendingSaves[proxy], pending.credential == credential else { return }
    pendingSaves[proxy] = nil
    await store.save(credential, for: proxy, realm: pending.realm)
  }

  /// The user's answer, from the sign-in already showing for the proxy if there is one.
  private func signIn(_ request: ProxySignInRequest) async -> ProxySignIn? {
    if let showing = signIns[request.proxy] { return await showing.value }
    let task = Task { [prompt] in await prompt(request) }
    signIns[request.proxy] = task
    let answer = await task.value
    signIns[request.proxy] = nil
    return answer
  }
}
