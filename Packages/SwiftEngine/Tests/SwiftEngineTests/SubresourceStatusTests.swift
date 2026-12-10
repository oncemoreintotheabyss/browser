import Fetch
import Testing
import WebURL

@testable import SwiftEngine

/// An error status from a subresource's server is a failed fetch, not the resource: its body is
/// an error page.
struct SubresourceStatusTests {
  @Test func aTransportsErrorStatusReachesFetch() async {
    let fetcher = TransportSubresourceFetcher(transport: FixtureTransport())
    let url = FixtureTransport.url("gone.404.js")

    let response = await fetcher.fetch(.image(at: url, for: FixtureTransport.url("page.html")))

    #expect(response.status == 404)
  }
}
