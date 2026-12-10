import Fetch
import Testing
import WebURL

@testable import SwiftEngine

/// A document's external classic scripts are fetched through Fetch as script requests that
/// carry the document's client, so its Content Security Policy applies to them.
@Suite struct ScriptRequestTests {
  @Test func aClassicScriptRequestIsANoCORSScriptRequestWithCredentials() {
    let document = WebURL("https://example.test/page.html")!
    let script = WebURL("https://elsewhere.test/a.js")!
    let request = Request.script(at: script, for: document)

    #expect(request.url == script)
    #expect(request.destination == .script)
    #expect(request.mode == .noCORS)
    #expect(request.credentialsMode == .include)
    #expect(request.referrer == .url(document))
  }

  @Test func everyScriptRequestCarriesTheClient() async {
    let fetcher = RecordingSubresourceFetcher()
    let page = WebURL("https://example.test/page.html")!
    let client = RequestClient.document(
      at: page, headers: [("Content-Security-Policy", "script-src 'self'")])

    _ = await ScriptFetcher(fetcher: fetcher).scripts(
      ["a.js", "https://elsewhere.test/b.js"], baseURL: page, fallbackEncoding: .utf8,
      client: client)

    #expect(fetcher.requests.count == 2)
    #expect(fetcher.requests.allSatisfy { $0.destination == .script })
    #expect(fetcher.requests.allSatisfy { $0.client?.cspList.policies.count == 1 })
  }
}
