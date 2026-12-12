import Testing
import WebURL

/// Runs the two subtests of upstream's `url-searchparams.any.js` that are
/// about keeping a URL and its query object in step, over `LinkedURL`. The
/// other two check the JavaScript objects themselves (the getter's object
/// identity, the read-only attribute's `TypeError`) and are not run here.
@Suite struct URLSearchParamsConformanceTests {
  @Test func urlSearchParamsAnyJS() throws {
    let results = [
      ConformanceRatchet.Result(
        name: "URL.searchParams updating, clearing",
        passed: updatingAndClearing()
      ),
      ConformanceRatchet.Result(
        name: "URL.searchParams and URL.search setters, update propagation",
        passed: updatePropagation() && updatePropagationOfALeadingQuestionMark()
      ),
    ]
    try ConformanceRatchet(upstreamFile: "url-searchparams.any.js")
      .verify(results, upstreamTotal: 4)
  }

  @Test func emptyingTheListRemovesTheQuery() throws {
    var url = try #require(LinkedURL("sc:path?a=b"))
    url.updateSearchParams { $0.delete(name: "a") }
    #expect(url.url.query == nil)
    #expect(url.url.attributes.href == "sc:path")
  }

  private func updatingAndClearing() -> Bool {
    guard var url = LinkedURL("http://example.org/?a=b") else { return false }
    guard url.searchParams.serialized == "a=b" else { return false }
    url.updateSearchParams { $0.set(name: "a", value: "b") }
    guard url.searchParams.serialized == "a=b", url.url.attributes.search == "?a=b" else {
      return false
    }
    url.setSearch("")
    return url.searchParams.serialized == "" && url.url.attributes.search == ""
  }

  private func updatePropagation() -> Bool {
    guard var url = LinkedURL("http://example.org/file?a=b&c=d") else { return false }
    guard url.url.attributes.search == "?a=b&c=d", url.searchParams.serialized == "a=b&c=d" else {
      return false
    }
    for search in ["e=f&g=h", "?e=f&g=h"] {
      url.setSearch(search)
      guard url.url.attributes.search == "?e=f&g=h", url.searchParams.serialized == "e=f&g=h"
      else { return false }
    }
    url.updateSearchParams { $0.append(name: "i", value: " j ") }
    guard url.url.attributes.search == "?e=f&g=h&i=+j+",
      url.searchParams.serialized == "e=f&g=h&i=+j+",
      url.searchParams.get("i") == " j "
    else { return false }
    url.updateSearchParams { $0.set(name: "e", value: "updated") }
    return url.url.attributes.search == "?e=updated&g=h&i=+j+"
      && url.searchParams.get("e") == "updated"
  }

  /// The end of the same subtest: a query that starts with `?`.
  private func updatePropagationOfALeadingQuestionMark() -> Bool {
    guard var url = LinkedURL("http://example.org/file??a=b&c=d") else { return false }
    guard url.url.attributes.search == "??a=b&c=d", url.searchParams.serialized == "%3Fa=b&c=d"
    else { return false }
    guard url.setHref("http://example.org/file??a=b") else { return false }
    return url.url.attributes.search == "??a=b" && url.searchParams.serialized == "%3Fa=b"
  }
}
