import ScriptEngineInterface
import Testing

@MainActor
@Suite struct FrameNavigationTests {
  @Test func anAbandonedNavigationGivesNoWindowAndFinishesWithTheEngine() {
    var finished = 0
    let navigation = FrameNavigation(makeWindow: { nil }, finish: { finished += 1 })

    #expect(navigation.makeWindow() == nil)
    navigation.finish()
    #expect(finished == 1)
  }

  @Test func aNavigationSaysWhetherItsDocumentGetsAnOpaqueOrigin() {
    let plain = FrameNavigation(makeWindow: { nil }, finish: {})
    let sandboxed = FrameNavigation(makeWindow: { nil }, finish: {}, sandboxesOrigin: true)

    #expect(!plain.sandboxesOrigin)
    #expect(sandboxed.sandboxesOrigin)
  }

  @Test func aNavigationIsAnIframesUnlessItSaysItIsADocumentsOwn() {
    let frame = FrameNavigation(makeWindow: { nil }, finish: {})
    let popup = FrameNavigation(makeWindow: { nil }, finish: {}, destination: "document")

    #expect(frame.destination == "iframe")
    #expect(popup.destination == "document")
  }

  @Test func aNavigationNamesTheIframesDocumentAsItsClient() {
    let client = ResourceClient(url: "https://example.org/", referrerPolicy: "no-referrer")
    let navigation = FrameNavigation(makeWindow: { nil }, finish: {}, client: client)

    #expect(FrameNavigation(makeWindow: { nil }, finish: {}).client == nil)
    #expect(navigation.client == client)
  }

  @Test func aNavigationsReferrerPolicyIsEmptyUnlessItsHyperlinkSetsOne() {
    let plain = FrameNavigation(makeWindow: { nil }, finish: {})
    let link = FrameNavigation(
      makeWindow: { nil }, finish: {}, destination: "document", referrerPolicy: "no-referrer")

    #expect(plain.referrerPolicy.isEmpty)
    #expect(link.referrerPolicy == "no-referrer")
  }

  @Test func aNavigationCarriesTheBlobItsURLNamed() {
    let blob = ResourceBlob(bytes: Array("<p>Hi".utf8), type: "text/html")
    let plain = FrameNavigation(makeWindow: { nil }, finish: {})
    let toBlob = FrameNavigation(makeWindow: { nil }, finish: {}, blobURLEntry: blob)

    #expect(plain.blobURLEntry == nil)
    #expect(toBlob.blobURLEntry == blob)
  }

  @Test func aNavigationPostsNothingUnlessAFormAsks() {
    let post = POSTResource(
      body: Array("name=value".utf8), contentType: "application/x-www-form-urlencoded")
    let plain = FrameNavigation(makeWindow: { nil }, finish: {})
    let submission = FrameNavigation(makeWindow: { nil }, finish: {}, post: post)

    #expect(plain.post == nil)
    #expect(submission.post == post)
  }

  @Test func aSourceIsAURLOrSrcdocMarkup() {
    #expect(FrameSource.url("https://example.org/") != FrameSource.srcdoc("https://example.org/"))
  }
}
