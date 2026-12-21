import Foundation
import Testing
import WPTPageFetching
import WebURL

/// `makeRequestURL(key, origins)` from web-platform-tests' `fetch/metadata/resources/helper.sub.js`
/// (commit 81d7e265a21b36ca4e752e6359d2024d8fffba78), with wptserve's host names and ports for
/// this run in place of its substitutions: a URL of `record-headers.py` on the last origin,
/// reached through `redirect.py` on each origin before it.
struct FetchMetadataRequestURL {
  static let recordPath = "/fetch/metadata/resources/record-headers.py?key="
  static let redirectPath = "/fetch/api/resources/redirect.py?location="

  /// What `encodeURIComponent` leaves as it is.
  static let unreserved = CharacterSet(
    charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")

  let server: WPTServer

  /// The URL for `key` through `origins`, by their names in `helper.sub.js`; with none, on
  /// `httpsOrigin`.
  func url(key: String, origins: [String]) throws -> String {
    guard let last = origins.last else { return try origin("httpsOrigin") + Self.recordPath + key }

    var url = try origin(last) + Self.recordPath + key
    for name in origins.dropLast().reversed() {
      let location = try #require(url.addingPercentEncoding(withAllowedCharacters: Self.unreserved))
      url = try origin(name) + Self.redirectPath + location
    }
    return url
  }

  /// `httpOrigin`, `httpSameSite`, `httpCrossSite`, and their `https` twins: the main host,
  /// its `www` subdomain, and the alternate host `alt`.
  func origin(_ name: String) throws -> String {
    let scheme = name.hasPrefix("https") ? "https" : "http"
    let kind = name.dropFirst(scheme.count)
    let url =
      switch kind {
      case "CrossSite": try server.url(scheme, host: server.alternateHosts["alt"], path: "/")
      case "Origin": try server.url(scheme, path: "/")
      case "SameSite": try server.url(scheme, subdomain: "www", path: "/")
      default: throw FetchMetadataOriginError(name: name)
      }
    return url.origin.serialized
  }
}

/// An origin name `helper.sub.js` does not define.
struct FetchMetadataOriginError: Error {
  let name: String
}
