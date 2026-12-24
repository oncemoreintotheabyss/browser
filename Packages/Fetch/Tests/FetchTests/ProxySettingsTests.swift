import Foundation
import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// Which proxy a connection goes through, from the system's proxy settings (fixtures in the
/// shape `CFNetworkCopySystemProxySettings` returns).
@Suite struct ProxySettingsTests {
  static func settings(_ name: String) throws -> ProxySettings {
    let url = Fixtures.root.appending(path: "Proxies/\(name).plist")
    let object = try PropertyListSerialization.propertyList(
      from: Data(contentsOf: url), format: nil)
    return ProxySettings(systemSettings: try #require(object as? [String: Any]))
  }

  static func route(_ settings: ProxySettings, _ url: String) throws -> ProxyRoute {
    settings.route(for: try HTTP1Endpoint(url: WebURL(url)!))
  }

  @Test func httpGoesToTheHTTPProxyAndHTTPSThroughTheHTTPSProxy() throws {
    let settings = try Self.settings("all")
    #expect(
      try Self.route(settings, "http://example.com/")
        == .forward(ProxyServer(host: "proxy.test", port: 3128)))
    #expect(
      try Self.route(settings, "https://example.com/")
        == .tunnel(ProxyServer(host: "secure-proxy.test", port: 3129)))
  }

  @Test func theAutoConfigurationURLIsReadWhenEnabled() throws {
    #expect(
      try Self.settings("auto-config").autoConfigurationURL
        == URL(string: "http://wpad.intranet.test/office.pac"))
    #expect(try Self.settings("none").autoConfigurationURL == nil)
  }

  @Test func exceptionsAndSimpleHostnamesGoDirect() throws {
    let settings = try Self.settings("all")
    for url in [
      "http://printer.local/", "https://intranet.test/", "http://169.254.10.20/",
      "http://localhost:8080/",
      "http://wiki/",
    ] {
      #expect(try Self.route(settings, url) == .direct, "\(url)")
    }
    #expect(try Self.route(settings, "http://169.255.0.1/") != .direct)
  }

  @Test func socksCarriesWhatNoOtherProxyDoes() throws {
    let settings = try Self.settings("socks-only")
    let socks = ProxyRoute.socks(ProxyServer(host: "socks.test", port: 1080))
    #expect(try Self.route(settings, "http://example.com/") == socks)
    #expect(try Self.route(settings, "https://example.com/") == socks)
  }

  @Test func noProxiesIsDirect() throws {
    let settings = try Self.settings("none")
    #expect(try Self.route(settings, "https://example.com/") == .direct)
    #expect(try Self.route(ProxySettings.none, "http://example.com/") == .direct)
  }
}
