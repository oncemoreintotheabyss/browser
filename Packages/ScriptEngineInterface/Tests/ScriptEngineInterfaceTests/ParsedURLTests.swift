import ScriptEngineInterface
import Testing

@Suite struct ParsedURLTests {
  @Test func aURLIncludesCredentialsWhenItHasAUsernameOrAPassword() {
    let none = ParsedURL(href: "https://example.org/", origin: "https://example.org")
    let username = ParsedURL(
      href: "https://a@example.org/", origin: "https://example.org", username: "a")
    let password = ParsedURL(
      href: "https://:b@example.org/", origin: "https://example.org", password: "b")

    #expect(!none.includesCredentials)
    #expect(username.includesCredentials)
    #expect(password.includesCredentials)
  }

  @Test func eachSettableAttributeReadsItsOwnValue() {
    let url = ParsedURL(
      href: "https://u:p@example.org:8080/a?b#c", origin: "https://example.org:8080",
      protocol: "https:", username: "u", password: "p", host: "example.org:8080",
      hostname: "example.org", port: "8080", pathname: "/a", search: "?b", hash: "#c")

    #expect(
      URLAttribute.allCases.map { url[$0] } == [
        "#c", "example.org:8080", "example.org", "p", "/a", "8080", "https:", "?b", "u",
      ])
  }
}
