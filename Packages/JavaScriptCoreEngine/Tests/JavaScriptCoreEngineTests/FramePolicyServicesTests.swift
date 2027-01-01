import ScriptEngineInterface
import Testing

/// A frame's document has a policy container of its own, so the page gives its window's host
/// services of its own (#4034), which the engine asks in place of the iframe's document's.
@MainActor
@Suite struct FramePolicyServicesTests {
  private func run(_ delivery: HeaderPolicyDelivery?) throws -> [String] {
    let frames = ManualFrames()
    let page = DocumentPage(
      "nonce.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html",
      policyDelivery: HeaderPolicyDelivery(isHeaderDelivered: false))
    try page.run("frame-src.js")
    try frames.load(
      0, page: "nonce.html", url: "https://example.org/dir/child.html", script: "nonce-hiding.js"
    ) { host in
      if let delivery { host.policyDelivery = delivery }
    }
    return Array(page.messages.dropFirst())
  }

  @Test func aFramesDocumentAsksTheServicesThePageGaveIt() throws {
    #expect(try run(HeaderPolicyDelivery()) == ["x/ y/y parsed-nonce/ circle-nonce/ z/z"])
  }

  @Test func aFramesDocumentAsksItsParentsServicesWhenThePageGivesItNone() throws {
    #expect(
      try run(nil) == ["x/x y/y parsed-nonce/parsed-nonce circle-nonce/circle-nonce z/z"])
  }
}
