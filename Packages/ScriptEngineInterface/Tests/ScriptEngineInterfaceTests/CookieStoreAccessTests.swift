import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Cookies that hold one cookie and reject a set with an empty name, answering at once.
@MainActor
private final class OneCookie: CookieStoreAccess {
  var cookie = ScriptCookie(name: "a", value: "1")

  func get(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<ScriptCookie?, CookieStoreRejection>) -> Void
  ) {
    completion(.success(options.name == cookie.name ? cookie : nil))
  }

  func getAll(
    _ options: CookieStoreQuery,
    completion: @escaping @MainActor (Result<[ScriptCookie], CookieStoreRejection>) -> Void
  ) {
    completion(.success([cookie]))
  }

  func set(
    _ cookie: ScriptCookieInit, completion: @escaping @MainActor (CookieStoreRejection?) -> Void
  ) {
    guard !cookie.name.isEmpty else { return completion(.typeError("empty name")) }
    self.cookie = ScriptCookie(name: cookie.name, value: cookie.value)
    completion(nil)
  }

  func delete(
    _ options: ScriptCookieDeletion,
    completion: @escaping @MainActor (CookieStoreRejection?) -> Void
  ) {
    completion(.securityError("opaque origin"))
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
@Suite struct CookieStoreAccessTests {
  @Test func aHostHasCookiesOnlyWhenThePageGivesThem() {
    let without = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(), cookieStore: OneCookie())

    #expect(without.cookieStore == nil)
    #expect(with.cookieStore != nil)
  }

  @Test func theDictionariesHaveTheirWebIDLDefaults() {
    let cookie = ScriptCookieInit(name: "a", value: "1")
    #expect(cookie.expires == nil && cookie.domain == nil && cookie.maxAge == nil)
    #expect(cookie.path == "/" && cookie.sameSite == "strict" && !cookie.partitioned)

    let deletion = ScriptCookieDeletion(name: "a")
    #expect(deletion.domain == nil && deletion.path == "/" && !deletion.partitioned)
    #expect(CookieStoreQuery() == CookieStoreQuery(name: nil, url: nil))
  }

  @Test func eachMethodAnswersThroughItsCompletion() {
    let cookies = OneCookie()
    var answers: [String] = []
    cookies.set(ScriptCookieInit(name: "b", value: "2")) { answers.append("\($0 == nil)") }
    cookies.set(ScriptCookieInit(name: "", value: "2")) { answers.append("\($0 != nil)") }
    cookies.get(CookieStoreQuery(name: "b")) { answers.append("\((try? $0.get())??.value ?? "")") }
    cookies.getAll(CookieStoreQuery()) { answers.append("\((try? $0.get())?.count ?? 0)") }
    cookies.delete(ScriptCookieDeletion(name: "b")) {
      answers.append("\($0 == .securityError("opaque origin"))")
    }

    #expect(answers == ["true", "true", "2", "1", "true"])
  }
}
