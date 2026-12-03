import Testing
import WebURL

@Suite struct AttributeSettersTests {
  private func url(_ input: String) throws -> WebURL {
    try #require(WebURL(input))
  }

  @Test func setsTheProtocol() throws {
    var url = try url("http://example.com:443/")
    url.attributes.protocol = "HTTPS"
    #expect(url.serialized == "https://example.com/")
    url.attributes.protocol = "wss:ignored"
    #expect(url.scheme == "wss")
  }

  @Test func refusesToCrossBetweenSpecialAndOtherSchemes() throws {
    var url = try url("http://example.com/")
    url.attributes.protocol = "mailto"
    #expect(url.scheme == "http")
    url.attributes.protocol = ""
    #expect(url.scheme == "http")
  }

  @Test func setsCredentials() throws {
    var url = try url("https://example.com/")
    url.attributes.username = "us er"
    url.attributes.password = "p@ss:word"
    #expect(url.serialized == "https://us%20er:p%40ss%3Aword@example.com/")
  }

  @Test func ignoresCredentialsAndPortWhereAURLCannotHaveThem() throws {
    var url = try url("file:///etc/hosts")
    url.attributes.username = "user"
    url.attributes.password = "pass"
    url.attributes.port = "8080"
    #expect(url.serialized == "file:///etc/hosts")
  }

  @Test func setsTheHostAndThePortTogether() throws {
    var url = try url("https://example.com:8080/a")
    url.attributes.host = "Example.ORG:9090"
    #expect(url.serialized == "https://example.org:9090/a")
    url.attributes.host = "example.net"
    #expect(url.serialized == "https://example.net:9090/a")
  }

  @Test func hostnameSetterRefusesAPort() throws {
    var url = try url("https://example.com:8080/a")
    url.attributes.hostname = "example.org:9090"
    #expect(url.serialized == "https://example.com:8080/a")
    url.attributes.hostname = "example.org"
    #expect(url.serialized == "https://example.org:8080/a")
  }

  @Test func keepsTheHostWhenTheNewOneIsInvalid() throws {
    var url = try url("https://example.com/")
    url.attributes.host = "exa mple.org"
    #expect(url.attributes.host == "example.com")
    url.attributes.host = ""
    #expect(url.attributes.host == "example.com")
  }

  @Test func setsAndRemovesThePort() throws {
    var url = try url("https://example.com/")
    url.attributes.port = "8443"
    #expect(url.port == 8443)
    url.attributes.port = "443"
    #expect(url.port == nil)
    url.attributes.port = "99999"
    #expect(url.port == nil)
    url.attributes.port = "81abc"
    #expect(url.port == 81)
    url.attributes.port = ""
    #expect(url.port == nil)
  }

  @Test func setsThePathname() throws {
    var url = try url("https://example.com/a/b?q#f")
    url.attributes.pathname = "c/../d e?#"
    #expect(url.serialized == "https://example.com/d%20e%3F%23?q#f")
  }

  @Test func setsAndRemovesTheSearch() throws {
    var url = try url("https://example.com/a#f")
    url.attributes.search = "?a b#"
    #expect(url.serialized == "https://example.com/a?a%20b%23#f")
    url.attributes.search = "x"
    #expect(url.query == "x")
    url.attributes.search = ""
    #expect(url.query == nil)
  }

  @Test func setsAndRemovesTheHash() throws {
    var url = try url("https://example.com/a")
    url.attributes.hash = "#a b"
    #expect(url.serialized == "https://example.com/a#a%20b")
    url.attributes.hash = "x"
    #expect(url.fragment == "x")
    url.attributes.hash = ""
    #expect(url.fragment == nil)
  }

  @Test func leavesAnOpaquePathAlone() throws {
    var url = try url("mailto:someone@example.com")
    url.attributes.pathname = "/other"
    url.attributes.host = "example.org"
    url.attributes.hostname = "example.org"
    #expect(url.serialized == "mailto:someone@example.com")
  }
}
