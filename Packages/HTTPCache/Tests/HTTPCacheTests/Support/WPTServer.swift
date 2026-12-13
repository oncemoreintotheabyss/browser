import Foundation
import Testing
import WebURL

@testable import Fetch

/// web-platform-tests' wptserve as `script/wpt-server` runs it beside this test run: its host
/// names and the ports picked for the run, read from the config `WPT_SERVER_CONFIG` names.
/// nil when the tests run without it (a plain `swift test`). The same as Fetch's test support,
/// which reaches the server through Fetch's test-only `TestServerAccess`.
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
  static let certificateAuthority = Fixtures.package.appending(
    path: "Suites/wpt/tools/certs/cacert.pem")

  /// The URL of `path` on `subdomain` of the browser host, over the first port wptserve
  /// serves `scheme` on.
  func url(_ scheme: String, subdomain: String? = nil, path: String) throws -> WebURL {
    let host = [subdomain, browserHost].compactMap(\.self).joined(separator: ".")
    let port = try #require(ports[scheme]?.first, "wptserve has no \(scheme) port")
    return try #require(WebURL("\(scheme)://\(host):\(port)\(path)"))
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
