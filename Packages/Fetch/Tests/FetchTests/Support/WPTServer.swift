import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' wptserve as `script/wpt-server` runs it beside this test run: its
/// host names and the ports picked for the run, read from the config `WPT_SERVER_CONFIG`
/// names. nil when the tests run without it (a plain `swift test`).
struct WPTServer: Decodable {
  /// `web-platform.test`.
  var browserHost: String
  /// The alternate hosts by name; `alt` is `not-web-platform.test`.
  var alternateHosts: [String: String]
  /// The ports by protocol: `http`, `https`, and `h2`.
  var ports: [String: [Int]]

  enum CodingKeys: String, CodingKey {
    case alternateHosts = "alternate_hosts"
    case browserHost = "browser_host"
    case ports
  }

  static let current: WPTServer? = {
    guard let path = ProcessInfo.processInfo.environment["WPT_SERVER_CONFIG"],
      let data = FileManager.default.contents(atPath: path)
    else { return nil }
    return try? JSONDecoder().decode(WPTServer.self, from: data)
  }()

  /// Whether tests that need wptserve run: when it is there, and always in CI (GitHub
  /// Actions sets `CI`), where it must be.
  static var isAvailable: Bool {
    current != nil || ProcessInfo.processInfo.environment["CI"] != nil
  }

  /// wptserve's test certificate authority, which signs its certificate for every host.
  static let certificateAuthority = Fixtures.suites.appending(path: "wpt/tools/certs/cacert.pem")

  /// The URL of `path` on `subdomain` of `host` (the browser host by default), over the
  /// first port wptserve serves `scheme` on.
  func url(
    _ scheme: String, subdomain: String? = nil, host: String? = nil, path: String
  ) throws -> WebURL {
    let domain = [subdomain, host ?? browserHost].compactMap(\.self).joined(separator: ".")
    let port = try #require(ports[scheme]?.first, "wptserve has no \(scheme) port")
    let urlScheme = scheme == "h2" ? "https" : scheme
    return try #require(WebURL("\(urlScheme)://\(domain):\(port)\(path)"))
  }

  /// A real network that reaches wptserve by its host names and trusts its certificate
  /// authority for them.
  func network() throws -> NetworkFrameworkHTTP {
    let pem = try String(contentsOf: Self.certificateAuthority, encoding: .utf8)
    let access = try #require(
      TestServerAccess(
        domains: [browserHost] + alternateHosts.values.sorted(),
        certificateAuthorityPEM: pem),
      "tools/certs/cacert.pem is not a certificate")
    return NetworkFrameworkHTTP(timeout: .seconds(10), testServer: access)
  }
}
