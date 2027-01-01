import WebURL

/// A fully active document as the Storage Access API judges it: whether it can reach its
/// unpartitioned cookies (`document.hasStorageAccess()`), and how the browser answers when it
/// asks to (`document.requestStorageAccess()`).
///
/// The caller compares sites, since what a site is belongs to Cookies (`Site`).
///
/// https://privacycg.github.io/storage-access/#the-document-object
public struct StorageAccessContext: Sendable {
  public var origin: WebURL.Origin
  public var topLevelOrigin: WebURL.Origin

  /// The environment's "has storage access": a request of this document was granted.
  public var hasStorageAccess = false
  /// Whether the document may use the `storage-access` feature.
  public var isAllowedByPermissionsPolicy = true
  /// Whether the document is "same authority" with the top-level document: of its site, with
  /// no document of another site between them.
  public var isSameAuthorityWithTopLevel = false
  /// Whether the document's site is the top-level site, whatever is between them.
  public var isSameSiteWithTopLevel = false
  /// The "sandbox storage access by user activation" flag.
  public var isSandboxedFromRequesting = false
  public var isSecureContext = true
  public var isTopLevel = false

  public init(origin: WebURL.Origin, topLevelOrigin: WebURL.Origin) {
    self.origin = origin
    self.topLevelOrigin = topLevelOrigin
  }

  /// The browser's explicit answer for a pair of sites, from its settings or a policy:
  /// "determine whether the user agent explicitly allows unpartitioned cookie access".
  public enum Setting: Sendable, Hashable {
    case allow
    case disallow
    case none
  }

  /// The `storage-access` permission for the pair of sites.
  public enum Permission: Sendable, Hashable {
    case denied
    case granted
    case prompt
  }

  /// How a call to `requestStorageAccess()` is answered.
  public enum RequestDecision: Sendable, Hashable {
    /// Reject with a `NotAllowedError`, first consuming the window's user activation when
    /// told to.
    case denied(consumesUserActivation: Bool)
    /// Set the environment's "has storage access", and resolve.
    case granted
    /// Request permission from the user, whose answer is then `granted` or
    /// `denied(consumesUserActivation: true)`.
    case prompt
  }

  /// What `hasStorageAccess()` resolves with. The permission is asked each time, so taking it
  /// back in the settings counts at once.
  ///
  /// https://privacycg.github.io/storage-access/#dom-document-hasstorageaccess
  public func canAccessUnpartitionedCookies(
    setting: Setting = .none, permission: Permission
  ) -> Bool {
    guard isSecureContext, !hasOpaqueOrigin else { return false }

    switch setting {
    case .allow: return true
    case .disallow: return false
    case .none: break
    }
    if isTopLevel || isSameAuthorityWithTopLevel { return true }
    return hasStorageAccess && (isSameSiteWithTopLevel || permission == .granted)
  }

  /// What `requestStorageAccess()` does. There is no Federated Credential Management, so its
  /// step, which grants access to a site the user signed in with, is left out.
  ///
  /// https://privacycg.github.io/storage-access/#dom-document-requeststorageaccess
  public func requestDecision(
    setting: Setting = .none, permission: Permission, hasTransientActivation: Bool
  ) -> RequestDecision {
    guard isSecureContext, isAllowedByPermissionsPolicy, !hasOpaqueOrigin,
      !isSandboxedFromRequesting
    else { return .denied(consumesUserActivation: false) }

    switch setting {
    case .allow: return .granted
    case .disallow: return .denied(consumesUserActivation: true)
    case .none: break
    }
    if isTopLevel || isSameSiteWithTopLevel { return .granted }

    switch permission {
    case .denied: return .denied(consumesUserActivation: true)
    case .granted: return .granted
    case .prompt:
      return hasTransientActivation ? .prompt : .denied(consumesUserActivation: true)
    }
  }

  /// Whether the document a navigation creates starts with its source's storage access: only
  /// when a frame navigates itself and stays in the origin it asked for.
  ///
  /// https://privacycg.github.io/storage-access/#navigation
  public static func keepsStorageAccess(
    sourceHasStorageAccess: Bool,
    navigatesItself: Bool,
    originalURL: WebURL,
    currentURL: WebURL,
    hasCrossOriginRedirects: Bool
  ) -> Bool {
    sourceHasStorageAccess && navigatesItself && !hasCrossOriginRedirects
      && Origins.isSameOrigin(originalURL.origin, currentURL.origin)
  }

  private var hasOpaqueOrigin: Bool {
    if case .opaque = origin { return true }
    if case .opaque = topLevelOrigin { return true }
    return false
  }
}
