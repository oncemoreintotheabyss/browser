import DocumentCookies
import Fetch
import Foundation
import JavaScriptCoreEngine
import PageFetching
import PageStyle
import Testing
import WPTPageFetching
import WPTTestharness

@testable import FetchTestSupport

extension TestharnessPage {
  /// Runs the page in JavaScriptCore with this package's rules, its fetches going to this
  /// run's wptserve (`WPTPageFetcher`), while holding one of `WPTPageSlots`' slots, or all of
  /// them when it runs `alone`. With `fetchesDocument`, the page's own document comes from
  /// wptserve too, rather than from the checkout. With `policies`, its Content Security
  /// Policies and its frames' are enforced, and its style is what they leave.
  @MainActor
  func runAgainstWPTServer(
    alone: Bool = false, fetchesDocument: Bool = false, policies: FetchedPagePolicies? = nil
  ) async throws -> TestharnessResults {
    let server = try #require(WPTServer.current)
    let fetcher = try await pageFetcher(server, policies: policies)
    let slots = WPTPageSlots.shared
    if alone { await slots.takeAll() } else { await slots.take() }
    do {
      let results = try await run(
        engine: JavaScriptCoreEngine(), selectors: PageSelectors(),
        computedStyle: policies?.page.computedStyle ?? NoPageComputedStyle(),
        headerRules: PageHeaderRules(), urls: PageURLs(),
        forms: PageForms(), mimeTypes: PageMIMETypes(), encodings: PageEncodings(),
        base64: PageBase64(), documentCookies: StoredDocumentCookies(store: fetcher.cookies),
        styleDeclarations: policies.map { _ in PageStyleDeclarations() },
        images: PageImages(), baseURLs: PageBaseURLs(),
        policies: policies.map { FetchedDocumentPolicies(run: $0, policies: $0.page) },
        referrerPolicy: fetcher.headerReferrerPolicy, fetchesDocument: fetchesDocument,
        webSockets: fetcher.webSockets, fetcher: fetcher)
      fetcher.webSockets.closeAll()
      if alone { await slots.giveAll() } else { await slots.give() }
      return results
    } catch {
      if alone { await slots.giveAll() } else { await slots.give() }
      throw error
    }
  }

  /// This package's fetcher for the page, with JSParser for opaque-response blocking, and the
  /// proxy auto-configuration file a script test's `// META: pac=` names.
  @MainActor
  private func pageFetcher(
    _ server: WPTServer, policies: FetchedPagePolicies?
  ) async throws -> WPTPageFetcher {
    let wptFolder = Fixtures.suites.appending(path: "wpt")
    var proxyAutoConfiguration: ProxyAutoConfiguration?
    if let path = try proxyAutoConfigurationPath() {
      proxyAutoConfiguration = try await server.proxyAutoConfiguration(
        path: path, wptFolder: wptFolder)
    }
    return try WPTPageFetcher(
      pageURL: url, server: server, wptFolder: wptFolder,
      javaScriptSyntax: JSParserSyntaxCheck(), proxyAutoConfiguration: proxyAutoConfiguration,
      policies: { policies?.policies(for: $0) })
  }

  /// The path in the value of a script test's `// META: pac=` line, among the comment lines it
  /// starts with, which may be relative to the script; nil for a page, or a script without one.
  private func proxyAutoConfigurationPath() throws -> String? {
    guard path.hasSuffix(".js") else { return nil }
    let source = try String(contentsOf: root.appending(path: path), encoding: .utf8)
    let comments = source.split(separator: "\n").prefix { $0.hasPrefix("//") }
    let prefix = "// META: pac="
    guard let line = comments.first(where: { $0.hasPrefix(prefix) }) else { return nil }
    let script = try #require(URL(string: url))
    return URL(string: String(line.dropFirst(prefix.count)), relativeTo: script)?.path()
  }
}
