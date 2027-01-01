import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// A fetcher that answers every request at once with a `200` echoing the request's body.
@MainActor
private final class EchoFetcher: ResourceFetching {
  var requests: [ResourceRequest] = []

  func fetch(
    _ request: ResourceRequest, completion: @escaping @MainActor (ResourceResponse?) -> Void
  ) {
    completion(fetchSynchronously(request))
  }

  func fetchSynchronously(_ request: ResourceRequest) -> ResourceResponse? {
    requests.append(request)
    return ResourceResponse(
      status: 200, statusText: "OK", headers: [HeaderEntry(name: "x-echo", value: "1")],
      body: request.body ?? [], urlList: [request.url])
  }
}

/// Selectors that never parse: these tests do not match anything.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

@MainActor
@Suite struct ResourceFetchingTests {
  @Test func aHostHasAFetcherOnlyWhenThePageGivesOne() {
    let without = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(), fetcher: EchoFetcher())

    #expect(without.fetcher == nil)
    #expect(with.fetcher != nil)
  }

  @Test func aRequestIsAGETInModeCORSUnlessToldOtherwise() {
    let request = ResourceRequest(url: "https://example.org/")

    #expect(request.method == "GET")
    #expect(request.mode == "cors")
    #expect(request.credentials == "same-origin")
    #expect(request.redirect == "follow")
    #expect(request.body == nil)
    #expect(!request.usesCORSPreflight)
    #expect(!request.usesURLCredentials)
    #expect(request.blobURLEntry == nil)
    #expect(request.origin == nil)
    #expect(request.initiator == "")
    #expect(request.destination == "")
  }

  @Test func aRequestCarriesItsDestination() {
    let request = ResourceRequest(url: "https://example.org/a.js", destination: "script")

    #expect(request.destination == "script")
  }

  @Test func aRequestCarriesItsInitiator() {
    let request = ResourceRequest(url: "https://example.org/next.html", initiator: "prefetch")

    #expect(request.initiator == "prefetch")
    #expect(request.destination == "")
  }

  @Test func aRequestCarriesTheOriginOfTheDocumentThatMadeIt() {
    let opaque = DocumentOrigin.opaque(OpaqueOriginID())
    let fromFrame = ResourceRequest(url: "https://example.org/", origin: opaque)
    let fromRemote = ResourceRequest(
      url: "https://example.org/", origin: .tuple("https://www1.example.org"))

    #expect(fromFrame.origin == opaque)
    #expect(fromFrame.origin != .opaque(OpaqueOriginID()))
    #expect(fromRemote.origin?.serialized == "https://www1.example.org")
  }

  @Test func theFetcherAnswersThroughTheCompletion() {
    let fetcher = EchoFetcher()
    var answered: ResourceResponse?
    let request = ResourceRequest(method: "POST", url: "https://example.org/", body: [1, 2])

    fetcher.fetch(request) { answered = $0 }

    #expect(answered?.body == [1, 2])
    #expect(answered?.url == "https://example.org/")
    #expect(answered?.type == "basic")
  }

  @Test func theFetcherAnswersASynchronousRequestBeforeReturning() {
    let fetcher = EchoFetcher()
    let request = ResourceRequest(method: "POST", url: "https://example.org/", body: [3])

    let answered = fetcher.fetchSynchronously(request)

    #expect(answered?.body == [3])
    #expect(fetcher.requests == [request])
  }

  @Test func aFetcherBlocksNoURLAsMixedContentUnlessItSaysSo() {
    let fetcher = EchoFetcher()

    #expect(!fetcher.blocksAsMixedContent("http://example.org/"))
  }

  @Test func aResponseIsRedirectedWhenItsURLListHasMoreThanOneURL() {
    let direct = ResourceResponse(status: 200, urlList: ["https://example.org/"])
    let redirected = ResourceResponse(
      status: 200, urlList: ["https://example.org/", "https://example.org/moved"])

    #expect(direct.isRedirected == false)
    #expect(redirected.isRedirected)
    #expect(redirected.url == "https://example.org/moved")
  }
}
