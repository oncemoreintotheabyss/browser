import Foundation
import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// Which proxy a connection goes through when the network hands out a proxy auto-configuration
/// (PAC) script: CFNetwork runs its `FindProxyForURL`, and the first answer is the route.
@Suite struct ProxyAutoConfigurationTests {
  static func configuration() throws -> ProxyAutoConfiguration {
    let url = Fixtures.root.appending(path: "Proxies/office.pac")
    return ProxyAutoConfiguration(script: try String(contentsOf: url, encoding: .utf8))
  }

  static func route(_ url: String) throws -> ProxyRoute? {
    try configuration().route(for: try HTTP1Endpoint(url: WebURL(url)!))
  }

  @Test func aProxyAnswerIsForwardForHTTPAndATunnelForHTTPS() throws {
    #expect(
      try Self.route("http://example.com/") == .forward(ProxyServer(host: "proxy.test", port: 3128))
    )
    #expect(
      try Self.route("https://example.com/")
        == .tunnel(ProxyServer(host: "secure-proxy.test", port: 3129)))
  }

  @Test func directAndSOCKSAnswers() throws {
    #expect(try Self.route("http://wiki.intranet.test/") == .direct)
    #expect(
      try Self.route("http://socks.test/")
        == .socks(ProxyServer(host: "socks-proxy.test", port: 1080)))
  }

  @Test func aScriptThatDoesNotRunGivesNoAnswer() throws {
    let broken = ProxyAutoConfiguration(script: "function FindProxyForURL(url, host) {")
    #expect(broken.route(for: try HTTP1Endpoint(url: WebURL("http://example.com/")!)) == nil)
  }

  @Test func theScriptIsFetchedFromItsURL() async throws {
    var settings = ProxySettings()
    settings.autoConfigurationURL = Fixtures.root.appending(path: "Proxies/office.pac")

    let resolved = await ProxyAutoConfigurationScripts().resolve(settings)

    #expect(resolved.autoConfiguration == (try Self.configuration()))
  }

  @Test func aScriptThatCannotBeFetchedLeavesTheManualProxies() async throws {
    var settings = ProxySettings(http: ProxyServer(host: "manual.test", port: 8080))
    settings.autoConfigurationURL = Fixtures.root.appending(path: "Proxies/missing.pac")

    let resolved = await ProxyAutoConfigurationScripts().resolve(settings)

    #expect(resolved == settings)
  }

  @Test func theAutoConfigurationComesBeforeTheManualProxies() throws {
    var settings = ProxySettings(http: ProxyServer(host: "manual.test", port: 8080))
    settings.autoConfiguration = try Self.configuration()

    let route = settings.route(for: try HTTP1Endpoint(url: WebURL("http://wiki.intranet.test/")!))

    #expect(route == .direct)
  }
}
