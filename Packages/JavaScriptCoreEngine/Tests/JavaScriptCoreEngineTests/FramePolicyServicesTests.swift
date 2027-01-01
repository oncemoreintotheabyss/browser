import ScriptEngineInterface
import Testing

/// A frame's document has a policy container of its own, so the page gives its window's host
/// services of its own (#4034) once the window's realm is made, which the engine asks in
/// place of the iframe's document's.
@MainActor
@Suite struct FramePolicyServicesTests {
  private static let hidden = ["x/ y/y parsed-nonce/ circle-nonce/ z/z"]
  private static let kept = [
    "x/x y/y parsed-nonce/parsed-nonce circle-nonce/circle-nonce z/z"
  ]

  /// What `nonce-hiding.js` prints in the document of an iframe of a page with `parent`,
  /// whose window's host `prepare` changes.
  private func nonces(
    parent: HeaderPolicyDelivery?, prepare: (DocumentHost) -> Void
  ) throws -> [String] {
    let frames = ManualFrames()
    let page = DocumentPage(
      "nonce.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html",
      policyDelivery: parent)
    try page.run("frame-src.js")
    try frames.load(
      0, page: "nonce.html", url: "https://example.org/dir/child.html",
      script: "nonce-hiding.js", prepare: prepare)
    return Array(page.messages.dropFirst())
  }

  @Test func aFramesDocumentAsksItsParentsServicesWhenThePageGivesItNone() throws {
    #expect(try nonces(parent: HeaderPolicyDelivery()) { _ in } == Self.hidden)
  }

  @Test func aServiceThePageAddsOnceTheRealmIsMadeIsAsked() throws {
    let own = HeaderPolicyDelivery()
    #expect(try nonces(parent: nil) { $0.policyDelivery = own } == Self.hidden)
  }

  @Test func aServiceThePageReplacesIsNotAskedAgain() throws {
    let own = HeaderPolicyDelivery(isHeaderDelivered: false)
    #expect(try nonces(parent: HeaderPolicyDelivery()) { $0.policyDelivery = own } == Self.kept)
  }

  @Test func aFramesDocumentFetchesThroughTheFetcherThePageGaveIt() throws {
    let frames = ManualFrames()
    let parents = ManualFetcher()
    let own = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: parents,
      frames: frames, url: "https://example.org/dir/page.html")
    try page.run("frame-src.js")
    try frames.load(
      0, page: "bindings.html", url: "https://example.org/dir/child.html",
      script: "frame-own-fetch.js"
    ) { $0.fetcher = own }

    #expect(own.requests.map(\.url) == ["https://example.org/dir/data.json"])
    #expect(parents.requests.isEmpty)
  }
}
