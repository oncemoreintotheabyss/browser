import WebURL

/// A request's "eligible for storage-access": whether a storage access permission granted
/// earlier counts when its cookies are chosen. Fetch keeps it on the request, and the cookie
/// store reads it.
///
/// https://privacycg.github.io/storage-access/#request-eligible-for-storage-access
public enum StorageAccessEligibility: Sendable, Hashable {
  case eligible
  case ineligible
  /// The request has nothing to do with storage access: no client, or not in a cross-site
  /// frame.
  case unset

  /// What the decision reads from a request's client.
  public struct Client: Sendable, Hashable {
    /// Whether the client's ancestry is "cross-site": it or an ancestor of it is a frame of
    /// another site.
    public var isCrossSite: Bool
    /// The environment's "has storage access".
    public var hasStorageAccess: Bool

    public init(isCrossSite: Bool, hasStorageAccess: Bool) {
      self.isCrossSite = isCrossSite
      self.hasStorageAccess = hasStorageAccess
    }
  }

  /// "Determine the initial storage-access eligibility". A frame's access covers requests to
  /// its own origin only, not those it makes to other sites.
  ///
  /// - Parameter isAllowedByPermissionsPolicy: "Should request be allowed to use feature?" for
  ///   `storage-access`.
  ///
  /// https://privacycg.github.io/storage-access/#determine-the-initial-storage-access-eligibility
  public init(
    client: Client?,
    requestOrigin: WebURL.Origin,
    url: WebURL,
    isAllowedByPermissionsPolicy: Bool
  ) {
    guard let client, client.isCrossSite else {
      self = .unset
      return
    }
    let isEligible =
      client.hasStorageAccess && Origins.isSameOrigin(requestOrigin, url.origin)
      && isAllowedByPermissionsPolicy
    self = isEligible ? .eligible : .ineligible
  }

  /// The eligibility after HTTP-redirect fetch follows a redirect: one to another origin
  /// loses it.
  ///
  /// https://privacycg.github.io/storage-access/#http-redirect-fetch
  public func redirected(from currentURL: WebURL, to locationURL: WebURL) -> Self {
    guard self != .unset, !Origins.isSameOrigin(currentURL.origin, locationURL.origin) else {
      return self
    }
    return .ineligible
  }
}
