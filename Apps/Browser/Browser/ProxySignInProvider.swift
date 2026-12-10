import BrowserUI
import Fetch
import ProxyCredentials

/// The answer to a proxy that asks for a user name and password: the
/// Keychain first, then `BrowserUI`'s sign-in sheet, converting between the
/// two packages' types.
enum ProxySignInProvider {
  static func make(signIns: SignInPrompts) -> any ProxyCredentialProvider {
    PromptingProxyCredentialProvider(store: KeychainProxyPasswords()) { request in
      let shown = SignInRequest(
        host: request.proxy.host,
        port: Int(request.proxy.port),
        realm: request.realm,
        userName: request.rejectedUser ?? "")
      guard let answer = await signIns.ask(shown) else { return nil }

      let credential = ProxyCredential(user: answer.userName, password: answer.password)
      return ProxySignIn(credential: credential, save: answer.save)
    }
  }
}
