import Cookies
import Testing
import WebURL

struct SiteTests {
  private func origin(_ url: String) -> WebURL.Origin {
    WebURL(url)!.origin
  }

  private func status(_ url: String, _ siteForCookies: String?) -> SameSiteStatus {
    SameSiteStatus(url: WebURL(url)!, siteForCookies: siteForCookies.map(origin))
  }

  @Test func usesTheRegistrableDomain() {
    #expect(Site(origin("https://a.b.example.co.uk:8443/"))?.host == "example.co.uk")
    #expect(Site(origin("https://a.b.example.co.uk/"))?.scheme == "https")
  }

  @Test func usesTheHostWhenThereIsNoRegistrableDomain() {
    #expect(Site(origin("http://localhost/"))?.host == "localhost")
    #expect(Site(origin("http://192.168.0.1/"))?.host == "192.168.0.1")
    #expect(Site(origin("http://[::1]/"))?.host == "[::1]")
  }

  @Test func hasNoSiteForAnOpaqueOrigin() {
    #expect(Site(origin("data:text/plain,hi")) == nil)
  }

  @Test func treatsSubdomainsOfARegistrableDomainAsSameSite() {
    #expect(status("https://api.example.com/", "https://www.example.com") == .sameSite)
  }

  @Test func treatsOtherRegistrableDomainsAsCrossSite() {
    #expect(status("https://example.org/", "https://example.com") == .crossSite)
    #expect(status("https://a.github.io/", "https://b.github.io") == .crossSite)
  }

  @Test func comparesSchemes() {
    #expect(status("http://example.com/", "https://example.com") == .crossSite)
  }

  @Test func treatsARequestWithoutAClientAsSameSite() {
    #expect(status("https://example.com/", nil) == .sameSite)
  }

  @Test func treatsAnOpaqueSiteForCookiesAsCrossSite() {
    #expect(status("https://example.com/", "data:text/plain,hi") == .crossSite)
  }
}
