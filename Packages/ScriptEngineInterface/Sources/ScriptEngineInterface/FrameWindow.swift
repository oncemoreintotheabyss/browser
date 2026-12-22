/// An iframe's window that a navigation made: the realm its document's scripts run in, and
/// the host its document goes in, with the services of the iframe's own document's host.
@MainActor
public struct FrameWindow {
  /// The window's realm.
  public let realm: any ScriptRealm

  /// The window's host, which holds no document until the page parses one into it.
  public let host: DocumentHost

  public init(realm: any ScriptRealm, host: DocumentHost) {
    self.realm = realm
    self.host = host
  }
}
