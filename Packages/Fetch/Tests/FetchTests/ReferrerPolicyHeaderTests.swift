import Testing

@testable import Fetch

/// "Parse a referrer policy from a `Referrer-Policy` header".
@Suite struct ReferrerPolicyHeaderTests {
  private func policy(_ values: [String]) -> ReferrerPolicy {
    ReferrerPolicy(header: HeaderList(values.map { Header(name: "Referrer-Policy", value: $0) }))
  }

  @Test(arguments: [
    ["origin"], ["no-referrer, origin"], ["no-referrer", "origin"], ["origin, Made-Up"],
    ["origin", ""], ["origin, ,"],
  ])
  func theLastKnownTokenIsThePolicy(values: [String]) {
    #expect(policy(values) == .origin)
  }

  /// One value that does not match the header's grammar fails the whole header (#4280).
  @Test(arguments: [
    ["origin", "origin no-referrer"], ["origin; unsafe-url", "origin"], ["\"origin\""],
    ["origin, policy2"], [], [""],
  ])
  func aHeaderThatIsNotAListOfTokensNamesNoPolicy(values: [String]) {
    #expect(policy(values) == .none)
  }
}
