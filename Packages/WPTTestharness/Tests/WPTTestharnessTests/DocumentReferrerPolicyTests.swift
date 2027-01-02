import Testing

@testable import WPTTestharness

/// The referrer policy a frame's response gives its document.
@Suite struct DocumentReferrerPolicyTests {
  @Test(arguments: [["no-referrer, origin"], ["no-referrer", "origin"], ["origin, Made-Up"]])
  func theLastKnownTokenIsThePolicy(values: [String]) {
    #expect(DocumentReferrerPolicy.fromHeader(values) == "origin")
  }

  /// One value that does not match the header's grammar fails the whole header (#4280).
  @Test(arguments: [["origin", "origin no-referrer"], ["\"origin\""], ["origin, policy2"], []])
  func aHeaderThatIsNotAListOfTokensNamesNoPolicy(values: [String]) {
    #expect(DocumentReferrerPolicy.fromHeader(values) == "")
  }
}
