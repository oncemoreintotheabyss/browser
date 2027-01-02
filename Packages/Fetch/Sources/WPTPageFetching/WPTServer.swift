import Fetch
import Foundation
import WebURL

/// web-platform-tests' wptserve as `script/wpt-server` runs it beside this test run: its
/// host names and the ports picked for the run, read from the config `WPT_SERVER_CONFIG`
/// names. nil when the tests run without it (a plain `swift test`).
public struct WPTServer: Decodable, Sendable {
  /// `web-platform.test`.
  public var browserHost: String
  /// The alternate hosts by name; `alt` is `not-web-platform.test`.
  public var alternateHosts: [String: String]
  /// The ports by protocol: `http`, `https`, `h2`, `ws`, and `wss`.
  public var ports: [String: [Int]]

  enum CodingKeys: String, CodingKey {
    case alternateHosts = "alternate_hosts"
    case browserHost = "browser_host"
    case ports
  }

  public static let current: WPTServer? = {
    guard let path = ProcessInfo.processInfo.environment["WPT_SERVER_CONFIG"],
      let data = FileManager.default.contents(atPath: path)
    else { return nil }
    return try? JSONDecoder().decode(WPTServer.self, from: data)
  }()

  /// Whether tests that need wptserve run: when it is there, and always in CI (GitHub
  /// Actions sets `CI`), where it must be.
  public static var isAvailable: Bool {
    current != nil || ProcessInfo.processInfo.environment["CI"] != nil
  }

  /// The URL of `path` on `subdomain` of `host` (the browser host by default), over the
  /// first port wptserve serves `scheme` on.
  public func url(
    _ scheme: String, subdomain: String? = nil, host: String? = nil, path: String
  ) throws -> WebURL {
    let domain = [subdomain, host ?? browserHost].compactMap(\.self).joined(separator: ".")
    guard let port = ports[scheme]?.first else {
      throw WPTServerError("wptserve has no \(scheme) port")
    }
    let urlScheme = scheme == "h2" ? "https" : scheme
    guard let url = WebURL("\(urlScheme)://\(domain):\(port)\(path)") else {
      throw WPTServerError("\(urlScheme)://\(domain):\(port)\(path) is not a URL")
    }
    return url
  }

  /// A real network that reaches wptserve by its host names and trusts its certificate
  /// authority, `tools/certs/cacert.pem` in `wptFolder` (the caller's `Suites/wpt`), for them.
  public func network(wptFolder: URL) throws -> NetworkFrameworkHTTP {
    let authority = wptFolder.appending(path: "tools/certs/cacert.pem")
    let pem = try String(contentsOf: authority, encoding: .utf8)
    guard
      let access = TestServerAccess(
        domains: [browserHost] + alternateHosts.values.sorted(), certificateAuthorityPEM: pem)
    else { throw WPTServerError("tools/certs/cacert.pem is not a certificate") }
    return NetworkFrameworkHTTP(timeout: .seconds(10), testServer: access)
  }

  /// The proxy auto-configuration file at `path` (a script test's `// META: pac=`), as
  /// wptserve serves it over `http`, its substitutions made.
  public func proxyAutoConfiguration(
    path: String, wptFolder: URL
  ) async throws -> ProxyAutoConfiguration {
    let url = try url("http", path: path)
    let response = try await network(wptFolder: wptFolder).send(Request(url: url))
    let body = try await response.body?.allBytes() ?? []
    guard response.status == 200, let script = String(validating: body, as: UTF8.self) else {
      throw WPTServerError("\(url) is not a proxy auto-configuration file")
    }
    return ProxyAutoConfiguration(script: script)
  }
}
