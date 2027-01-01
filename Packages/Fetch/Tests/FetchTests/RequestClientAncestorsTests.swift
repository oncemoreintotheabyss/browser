import Testing
import WebURL

@testable import Fetch

/// What a request's client takes from the documents it is framed in.
@Suite struct RequestClientAncestorsTests {
  private static func client(_ url: String, in ancestors: [String]) -> RequestClient {
    var client = RequestClient(creationURL: WebURL(url)!)
    client.setAncestorOrigins(ancestors.map { WebURL($0)!.origin })
    return client
  }

  @Test(arguments: ["https://a.test/", "http://a.test/"])
  func aTopLevelDocumentsClientStaysAsItIsMade(url: String) {
    let made = RequestClient(creationURL: WebURL(url)!)
    let client = Self.client(url, in: [])
    #expect(client.siteForCookies.serialized == made.siteForCookies.serialized)
    #expect(client.topLevelOrigin.serialized == made.topLevelOrigin.serialized)
    #expect(client.mixedContent == made.mixedContent)
  }

  @Test(arguments: [
    (frame: "https://www.a.test/", ancestors: ["https://a.test/"]),
    (frame: "https://a.test/", ancestors: ["https://b.a.test/", "https://c.a.test/"]),
  ])
  func aFrameAmongItsOwnSiteKeepsTheTopLevelSite(frame: String, ancestors: [String]) {
    let client = Self.client(frame, in: ancestors)
    #expect(client.siteForCookies.serialized == WebURL(ancestors.last!)!.origin.serialized)
  }

  @Test(arguments: [
    (frame: "https://b.test/", ancestors: ["https://a.test/"]),
    (frame: "https://a.test/", ancestors: ["https://b.test/", "https://a.test/"]),
    (frame: "http://a.test/", ancestors: ["https://a.test/"]),
    (frame: "data:text/html,", ancestors: ["https://a.test/"]),
  ])
  func aFrameWithAnotherSiteAboveItHasNoSiteForCookies(frame: String, ancestors: [String]) {
    let client = Self.client(frame, in: ancestors)
    #expect(client.hasCrossSiteAncestor)
    #expect(client.topLevelOrigin.serialized == WebURL(ancestors.last!)!.origin.serialized)
  }

  @Test func aFrameInASecurePageMayNotMixContent() {
    let inSecure = Self.client("http://a.test/", in: ["https://a.test/"])
    let inInsecure = Self.client("http://a.test/", in: ["http://b.test/"])
    #expect(inSecure.mixedContent.prohibitsMixedSecurityContexts)
    #expect(!inInsecure.mixedContent.prohibitsMixedSecurityContexts)
  }
}
