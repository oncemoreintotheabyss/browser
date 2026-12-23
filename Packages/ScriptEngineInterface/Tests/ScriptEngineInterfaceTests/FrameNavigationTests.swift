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

  @Test func aSourceIsAURLOrSrcdocMarkup() {
    #expect(FrameSource.url("https://example.org/") != FrameSource.srcdoc("https://example.org/"))
  }
}
