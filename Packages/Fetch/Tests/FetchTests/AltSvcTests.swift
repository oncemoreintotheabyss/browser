import Synchronization
import Testing
import WebURL

@testable import Fetch

/// `Alt-Svc` field values (RFC 7838 section 3) and what is remembered of them.
@Suite struct AltSvcTests {
  @Test func parsesAlternativesAndTheirParameters() {
    #expect(
      AltService.parse("h3=\":443\"; ma=3600, h2=\"alt.test:8443\"") == [
        AltService(protocolID: "h3", host: nil, port: 443, maxAge: 3_600),
        AltService(protocolID: "h2", host: "alt.test", port: 8_443, maxAge: 86_400),
      ])
    #expect(AltService.parse("clear") == nil)
    #expect(
      AltService.parse("h3=nonsense, h3=\":8443\"; persist=1") == [
        AltService(protocolID: "h3", host: nil, port: 8_443, maxAge: 86_400)
      ])
  }

  static func endpoint() throws -> HTTP1Endpoint {
    try HTTP1Endpoint(url: WebURL("https://example.test/")!)
  }

  @Test func remembersASameHostH3OfferUntilItExpires() throws {
    let now = Mutex(Duration.zero)
    let services = AltServices(uptime: { now.withLock { $0 } })
    let endpoint = try Self.endpoint()
    services.record("h3=\"other.test:443\", h3=\":4433\"; ma=60", for: endpoint)
    #expect(services.http3Port(for: endpoint) == 4_433)
    now.withLock { $0 = .seconds(61) }
    #expect(services.http3Port(for: endpoint) == nil)
  }

  @Test func clearWithdrawsAndABrokenEndpointIsLeftAlone() throws {
    let now = Mutex(Duration.zero)
    let services = AltServices(uptime: { now.withLock { $0 } })
    let endpoint = try Self.endpoint()
    services.record("h3=\":443\"", for: endpoint)
    services.markBroken(endpoint)
    #expect(services.http3Port(for: endpoint) == nil)
    now.withLock { $0 = .seconds(301) }
    #expect(services.http3Port(for: endpoint) == 443)
    services.record("clear", for: endpoint)
    #expect(services.http3Port(for: endpoint) == nil)
  }
}
