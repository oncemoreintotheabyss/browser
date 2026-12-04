import DisplayList
import Testing
import Typesetting

@testable import SwiftEngine

/// Where `anchors.html` scrolls to for each fragment, laid out with the fixed
/// width measurer in an 800 by 600 viewport; the page says where its targets
/// are.
@Suite struct IndicatedPartTests {
  private func rendered() async throws -> RenderedPage {
    RenderedPage(
      document: try await FixtureTransport.document("anchors.html"),
      viewport: Size(width: 800, height: 600),
      scale: 1,
      textMeasurer: FixedWidthTextMeasurer()
    )
  }

  @Test func anIdentifierScrollsToItsElement() async throws {
    #expect(try await rendered().scrollPosition(forFragment: "middle") == 1120)
  }

  @Test func aNamedAnchorScrollsToItsText() async throws {
    #expect(try await rendered().scrollPosition(forFragment: "named") == 2140)
  }

  @Test func aPercentEncodedFragmentIsDecodedWhenItMatchesNothingAsItIs() async throws {
    #expect(try await rendered().scrollPosition(forFragment: "caf%C3%A9") == 3160)
  }

  @Test func anEmptyFragmentAndTopScrollToTheTop() async throws {
    let page = try await rendered()
    #expect(page.scrollPosition(forFragment: "") == 0)
    #expect(page.scrollPosition(forFragment: "top") == 0)
    #expect(page.scrollPosition(forFragment: "TOP") == 0)
  }

  @Test func aFragmentThatMatchesNothingDoesNotScroll() async throws {
    #expect(try await rendered().scrollPosition(forFragment: "nowhere") == nil)
  }

  @Test func percentDecodingKeepsMalformedEscapes() {
    #expect(FragmentDecoding.percentDecoded("a%2") == "a%2")
    #expect(FragmentDecoding.percentDecoded("a%zz%41") == "a%zzA")
    #expect(FragmentDecoding.percentDecoded("%FF") == "\u{FFFD}")
  }
}
