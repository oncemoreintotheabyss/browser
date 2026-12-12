import Foundation
import Testing

@testable import Cookies

/// RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22) section 5.6.
struct SetCookieTests {
  private let now = Date(timeIntervalSince1970: 1_700_000_000)

  private func parse(_ header: String) -> SetCookie? {
    SetCookie(parsing: header, defaultPath: Array("/default".utf8), now: now)
  }

  private func bytes(_ text: String) -> [UInt8] {
    Array(text.utf8)
  }

  @Test func splitsTheNameAndValueAtTheFirstEqualsSign() {
    let cookie = parse("name=value=more")
    #expect(cookie?.name == bytes("name"))
    #expect(cookie?.value == bytes("value=more"))
    #expect(cookie?.attributes == [])
  }

  @Test func readsAPairWithoutEqualsSignAsAValueWithAnEmptyName() {
    let cookie = parse("value")
    #expect(cookie?.name == [])
    #expect(cookie?.value == bytes("value"))
  }

  @Test func trimsSpacesAndTabsAroundTheNameAndValue() {
    let cookie = parse(" \tna me \t= \tva lue\t ")
    #expect(cookie?.name == bytes("na me"))
    #expect(cookie?.value == bytes("va lue"))
  }

  @Test func ignoresAStringWithAControlCharacter() {
    #expect(parse("a=b\u{01}") == nil)
    #expect(parse("a=b; Path=/\u{7F}") == nil)
    #expect(parse("a=b\tc")?.value == bytes("b\tc"))
  }

  @Test func ignoresANameAndValueLongerThan4096Octets() {
    let name = String(repeating: "n", count: 2048)
    #expect(parse(name + "=" + String(repeating: "v", count: 2048)) != nil)
    #expect(parse(name + "=" + String(repeating: "v", count: 2049)) == nil)
  }

  @Test func countsOctetsOfIsomorphicText() {
    let cookie = parse("caf\u{E9}=\u{FF}")
    #expect(cookie?.name == [0x63, 0x61, 0x66, 0xE9])
    #expect(cookie?.value == [0xFF])
  }

  @Test func ignoresTextThatIsNotIsomorphic() {
    #expect(parse("snowman=\u{2603}") == nil)
  }

  @Test func readsFlagAttributesCaseInsensitively() {
    #expect(parse("a=b; secure; HTTPONLY")?.attributes == [.secure, .httpOnly])
  }

  @Test func ignoresUnknownAttributesAndEmptyOnes() {
    #expect(parse("a=b; ; Unknown=1; Secure;")?.attributes == [.secure])
  }

  @Test func ignoresAnAttributeValueLongerThan1024Octets() {
    let path = "/" + String(repeating: "p", count: 1024)
    #expect(parse("a=b; Path=" + path)?.attributes == [])
    #expect(
      parse("a=b; Path=" + path.dropLast())?.attributes == [.path(bytes(String(path.dropLast())))])
  }

  @Test func readsExpiresAsACookieDate() throws {
    let expected = try Date("2024-01-01T00:00:00Z", strategy: .iso8601)
    #expect(parse("a=b; Expires=Mon, 01 Jan 2024 00:00:00 GMT")?.attributes == [.expires(expected)])
    #expect(parse("a=b; Expires=tomorrow")?.attributes == [])
  }

  @Test func limitsExpiresTo400Days() {
    let limit = now.addingTimeInterval(34_560_000)
    #expect(parse("a=b; Expires=Fri, 01 Jan 2100 00:00:00 GMT")?.attributes == [.expires(limit)])
  }

  @Test func readsMaxAgeAsSecondsFromNow() {
    #expect(parse("a=b; Max-Age=60")?.attributes == [.maxAge(now.addingTimeInterval(60))])
    #expect(parse("a=b; max-age=0")?.attributes == [.maxAge(.distantPast)])
    #expect(parse("a=b; Max-Age=-5")?.attributes == [.maxAge(.distantPast)])
  }

  @Test func limitsMaxAgeTo400Days() {
    let limit = now.addingTimeInterval(34_560_000)
    #expect(parse("a=b; Max-Age=99999999999999999999999")?.attributes == [.maxAge(limit)])
  }

  @Test func ignoresMaxAgeThatIsNotAnInteger() {
    #expect(parse("a=b; Max-Age=")?.attributes == [])
    #expect(parse("a=b; Max-Age=+5")?.attributes == [])
    #expect(parse("a=b; Max-Age=-")?.attributes == [])
    #expect(parse("a=b; Max-Age=5s")?.attributes == [])
    #expect(parse("a=b; Max-Age=-5-")?.attributes == [])
  }

  @Test func dropsALeadingDotFromDomainAndLowercasesIt() {
    #expect(parse("a=b; Domain=.Example.COM")?.attributes == [.domain(bytes("example.com"))])
    #expect(parse("a=b; Domain=")?.attributes == [.domain([])])
  }

  @Test func usesTheDefaultPathForAPathThatDoesNotStartWithSlash() {
    #expect(parse("a=b; Path=/x/y")?.attributes == [.path(bytes("/x/y"))])
    #expect(parse("a=b; Path=x")?.attributes == [.path(bytes("/default"), isExplicit: false)])
    #expect(parse("a=b; Path=")?.attributes == [.path(bytes("/default"), isExplicit: false)])
  }

  @Test func readsSameSiteEnforcement() {
    #expect(parse("a=b; SameSite=strict")?.attributes == [.sameSite(.strict)])
    #expect(parse("a=b; SameSite=LAX")?.attributes == [.sameSite(.lax)])
    #expect(parse("a=b; SameSite=None")?.attributes == [.sameSite(.none)])
    #expect(parse("a=b; SameSite=yes")?.attributes == [.sameSite(.default)])
    #expect(parse("a=b; SameSite")?.attributes == [.sameSite(.default)])
  }

  @Test func keepsEveryAttributeInOrder() {
    let attributes = parse("a=b; Path=/1; Path=/2; Secure")?.attributes
    #expect(attributes == [.path(bytes("/1")), .path(bytes("/2")), .secure])
  }
}
