import Cookies
import Foundation
import WebURL

/// What connections are partitioned by: the site of the request's client's top-level origin.
/// The standard's key is that site and an implementation-defined second part, which is left
/// empty here. A request with no client has no key; an opaque top-level origin's site is the
/// origin itself, which `WebURL.Origin` gives no identity, so each such request gets a key of
/// its own and shares nothing.
///
/// https://fetch.spec.whatwg.org/#network-partition-keys
enum NetworkPartitionKey: Hashable, Sendable {
  case site(Site)
  case opaque(UUID)

  /// "Determine the network partition key" of the request's client, or nil without one.
  ///
  /// https://fetch.spec.whatwg.org/#request-determine-the-network-partition-key
  init?(_ request: Request) {
    guard let client = request.client else { return nil }

    if let site = Site(client.topLevelOrigin) {
      self = .site(site)
    } else {
      self = .opaque(UUID())
    }
  }
}
