import Cookies
import Testing

struct PublicSuffixListTests {
  private let list = PublicSuffixList.bundled

  @Test func findsSuffixesOfOneAndMoreLabels() {
    #expect(list.publicSuffix(of: "www.example.com") == "com")
    #expect(list.publicSuffix(of: "www.example.co.uk") == "co.uk")
  }

  @Test func usesThePrivateSection() {
    #expect(list.publicSuffix(of: "someone.github.io") == "github.io")
  }

  @Test func treatsAnUnlistedTopLevelDomainAsASuffix() {
    #expect(list.publicSuffix(of: "a.b.example") == "example")
    #expect(list.isPublicSuffix("localhost"))
  }

  @Test func appliesWildcardAndExceptionRules() {
    #expect(list.publicSuffix(of: "a.b.c.mm") == "c.mm")
    #expect(list.publicSuffix(of: "www.ck") == "ck")
    #expect(list.publicSuffix(of: "a.www.ck") == "ck")
    #expect(list.publicSuffix(of: "a.b.ck") == "b.ck")
  }

  @Test func matchesUnicodeRulesInTheirASCIIForm() {
    #expect(list.publicSuffix(of: "xn--85x722f.xn--55qx5d.cn") == "xn--55qx5d.cn")
  }

  @Test func answersWhetherADomainIsASuffix() {
    #expect(list.isPublicSuffix("co.uk"))
    #expect(!list.isPublicSuffix("example.co.uk"))
  }

  @Test func findsRegistrableDomains() {
    #expect(list.registrableDomain(of: "a.b.example.co.uk") == "example.co.uk")
    #expect(list.registrableDomain(of: "co.uk") == nil)
  }

  @Test func keepsATrailingDot() {
    #expect(list.publicSuffix(of: "example.com.") == "com.")
    #expect(list.registrableDomain(of: "www.example.com.") == "example.com.")
  }

  @Test func readsAListGivenAsText() {
    let custom = PublicSuffixList("// comment\nexample\n*.wild\n!keep.wild\n")
    #expect(custom.publicSuffix(of: "a.b.example") == "example")
    #expect(custom.publicSuffix(of: "a.b.wild") == "b.wild")
    #expect(custom.publicSuffix(of: "a.keep.wild") == "wild")
  }
}
