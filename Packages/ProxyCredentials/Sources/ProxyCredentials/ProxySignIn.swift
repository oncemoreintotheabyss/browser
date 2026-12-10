public import Fetch
import Foundation

/// What the user is asked when a proxy wants a user name and password.
public struct ProxySignInRequest: Sendable, Identifiable, Hashable {
  public let id = UUID()
  public var proxy: ProxyServer
  /// The protection space the proxy named, to show the user.
  public var realm: String?
  /// The user name of a credential the proxy just refused, to fill in again; nil the first
  /// time.
  public var rejectedUser: String?

  public init(proxy: ProxyServer, realm: String?, rejectedUser: String?) {
    self.proxy = proxy
    self.realm = realm
    self.rejectedUser = rejectedUser
  }
}

/// The user's answer: a credential, and whether to save it once the proxy takes it.
public struct ProxySignIn: Sendable, Hashable {
  public var credential: ProxyCredential
  public var save: Bool

  public init(credential: ProxyCredential, save: Bool) {
    self.credential = credential
    self.save = save
  }
}
