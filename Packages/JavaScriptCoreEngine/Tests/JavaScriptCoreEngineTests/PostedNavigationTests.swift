import ScriptEngineInterface
import Testing

@testable import JavaScriptCoreEngine

/// What a navigation posts, from the bindings to the page's frame loading.
///
/// https://html.spec.whatwg.org/multipage/browsing-the-web.html#post-resource
@MainActor
@Suite struct PostedNavigationTests {
  private let post = POSTResource(
    body: Array("name=value".utf8), contentType: "application/x-www-form-urlencoded")

  private func makePage(_ frames: ManualFrames) throws -> (DocumentPage, DOMBindings) {
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), frames: frames, url: "https://example.org/dir/page.html")
    let realm = try #require(page.realm as? JavaScriptCoreRealm)
    return (page, try #require(realm.bindings))
  }

  @Test func anIframesNavigationCarriesWhatItPosts() throws {
    let frames = ManualFrames()
    let (page, bindings) = try makePage(frames)
    try page.run("frame-src.js")
    let sourced = frames.navigations.count
    let document = try #require(page.host.document)
    let iframes = page.host.tree.dom.elements(
      withLocalName: "iframe", namespace: "http://www.w3.org/1999/xhtml", in: document)
    let iframe = try #require(iframes.first)

    bindings.navigateFrame(
      of: iframe, to: NavigationRequest(url: "https://example.org/submit", post: post))

    #expect(frames.navigations.prefix(sourced).allSatisfy { $0.post == nil })
    #expect(frames.sources.last == .url("https://example.org/submit"))
    #expect(frames.navigations.last?.post == post)
  }

  @Test func anOpenedWindowsNavigationCarriesWhatItPosts() throws {
    let frames = ManualFrames()
    let (_, bindings) = try makePage(frames)

    _ = bindings.auxiliaryWindows.open(
      NavigationRequest(url: "https://example.org/submit", post: post), opener: bindings)
    _ = bindings.auxiliaryWindows.open(
      NavigationRequest(url: "https://example.org/plain"), opener: bindings)

    #expect(frames.navigations.map(\.post) == [post, nil])
  }
}
