import Testing
import WebURL

@testable import WebSecurity

@Suite struct StorageAccessContextTests {
  /// An `https` frame of another site that may ask for access and has none.
  private let embed = StorageAccessContext(
    origin: WebURL("https://embed.example/")!.origin,
    topLevelOrigin: WebURL("https://top.example/")!.origin)

  // MARK: - hasStorageAccess()

  @Test func aCrossSiteFrameHasAccessOnceGrantedAndRequested() {
    var frame = embed
    #expect(!frame.canAccessUnpartitionedCookies(permission: .granted))

    frame.hasStorageAccess = true
    #expect(frame.canAccessUnpartitionedCookies(permission: .granted))
    // The user took the permission back.
    #expect(!frame.canAccessUnpartitionedCookies(permission: .prompt))
  }

  @Test func aTopLevelOrSameAuthorityDocumentHasAccess() {
    var page = embed
    page.isTopLevel = true
    #expect(page.canAccessUnpartitionedCookies(permission: .prompt))

    var frame = embed
    frame.isSameAuthorityWithTopLevel = true
    #expect(frame.canAccessUnpartitionedCookies(permission: .prompt))
  }

  @Test func aSameSiteFrameUnderAnotherSiteHasAccessOnceRequested() {
    var frame = embed
    frame.isSameSiteWithTopLevel = true
    #expect(!frame.canAccessUnpartitionedCookies(permission: .prompt))

    frame.hasStorageAccess = true
    #expect(frame.canAccessUnpartitionedCookies(permission: .prompt))
  }

  @Test func theUsersSettingDecidesBeforeAnythingElse() {
    var page = embed
    page.isTopLevel = true
    #expect(!page.canAccessUnpartitionedCookies(setting: .disallow, permission: .granted))
    #expect(embed.canAccessUnpartitionedCookies(setting: .allow, permission: .denied))
  }

  @Test func anOpaqueOriginOrInsecureContextNeverHasAccess() {
    var opaque = embed
    opaque.origin = .opaque
    var underOpaque = embed
    underOpaque.topLevelOrigin = .opaque
    var insecure = embed
    insecure.isSecureContext = false

    for context in [opaque, underOpaque, insecure] {
      #expect(!context.canAccessUnpartitionedCookies(setting: .allow, permission: .granted))
      #expect(
        context.requestDecision(setting: .allow, permission: .granted, hasTransientActivation: true)
          == .denied(consumesUserActivation: false))
    }
  }

  // MARK: - requestStorageAccess()

  @Test func aCrossSiteFramePromptsOnlyWithAUserGesture() {
    #expect(embed.requestDecision(permission: .prompt, hasTransientActivation: true) == .prompt)
    #expect(
      embed.requestDecision(permission: .prompt, hasTransientActivation: false)
        == .denied(consumesUserActivation: true))
  }

  @Test func anEarlierAnswerStands() {
    #expect(embed.requestDecision(permission: .granted, hasTransientActivation: false) == .granted)
    #expect(
      embed.requestDecision(permission: .denied, hasTransientActivation: true)
        == .denied(consumesUserActivation: true))
  }

  @Test func aTopLevelOrSameSiteDocumentIsGrantedWithoutAPrompt() {
    var page = embed
    page.isTopLevel = true
    var frame = embed
    frame.isSameSiteWithTopLevel = true

    for context in [page, frame] {
      #expect(
        context.requestDecision(permission: .denied, hasTransientActivation: false) == .granted)
    }
  }

  @Test func aSandboxOrThePermissionsPolicyForbidsAsking() {
    var sandboxed = embed
    sandboxed.isSandboxedFromRequesting = true
    var disallowed = embed
    disallowed.isAllowedByPermissionsPolicy = false

    for context in [sandboxed, disallowed] {
      #expect(
        context.requestDecision(permission: .granted, hasTransientActivation: true)
          == .denied(consumesUserActivation: false))
    }
  }

  @Test func theUsersSettingAnswersARequest() {
    #expect(
      embed.requestDecision(setting: .allow, permission: .denied, hasTransientActivation: false)
        == .granted)
    #expect(
      embed.requestDecision(setting: .disallow, permission: .granted, hasTransientActivation: true)
        == .denied(consumesUserActivation: true))
  }

  // MARK: - Navigation

  @Test func aFrameKeepsItsAccessOnlyWhenItNavigatesItselfWithinItsOrigin() {
    let kept = { (isSelf: Bool, url: String, crossOriginRedirect: Bool) in
      StorageAccessContext.keepsStorageAccess(
        sourceHasStorageAccess: true, navigatesItself: isSelf,
        originalURL: WebURL("https://embed.example/a")!, currentURL: WebURL(url)!,
        hasCrossOriginRedirects: crossOriginRedirect)
    }
    #expect(kept(true, "https://embed.example/b", false))
    #expect(!kept(false, "https://embed.example/b", false))
    #expect(!kept(true, "https://other.example/b", false))
    #expect(!kept(true, "https://embed.example/b", true))
  }
}
