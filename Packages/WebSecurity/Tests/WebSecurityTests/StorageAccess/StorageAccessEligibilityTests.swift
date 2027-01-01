import Testing
import WebURL

@testable import WebSecurity

@Suite struct StorageAccessEligibilityTests {
  private let embed = WebURL("https://embed.example/api")!
  private let other = WebURL("https://other.example/api")!

  private func eligibility(
    isCrossSite: Bool = true, hasStorageAccess: Bool = true, url: WebURL? = nil,
    isAllowed: Bool = true
  ) -> StorageAccessEligibility {
    StorageAccessEligibility(
      client: .init(isCrossSite: isCrossSite, hasStorageAccess: hasStorageAccess),
      requestOrigin: embed.origin, url: url ?? embed, isAllowedByPermissionsPolicy: isAllowed)
  }

  @Test func aCrossSiteFrameWithAccessIsEligibleForItsOwnOriginOnly() {
    #expect(eligibility() == .eligible)
    #expect(eligibility(url: other) == .ineligible)
  }

  @Test func aFrameWithoutAccessOrWithoutTheFeatureIsIneligible() {
    #expect(eligibility(hasStorageAccess: false) == .ineligible)
    #expect(eligibility(isAllowed: false) == .ineligible)
  }

  @Test func aRequestOutsideACrossSiteFrameIsUnset() {
    #expect(eligibility(isCrossSite: false) == .unset)
    #expect(
      StorageAccessEligibility(
        client: nil, requestOrigin: embed.origin, url: embed, isAllowedByPermissionsPolicy: true)
        == .unset)
  }

  @Test func aRedirectToAnotherOriginLosesEligibility() {
    let sameOrigin = WebURL("https://embed.example/elsewhere")!

    #expect(StorageAccessEligibility.eligible.redirected(from: embed, to: sameOrigin) == .eligible)
    #expect(StorageAccessEligibility.eligible.redirected(from: embed, to: other) == .ineligible)
    #expect(StorageAccessEligibility.unset.redirected(from: embed, to: other) == .unset)
  }
}
