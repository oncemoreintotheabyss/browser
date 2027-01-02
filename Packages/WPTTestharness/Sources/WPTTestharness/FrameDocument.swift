import DOM
import DocumentParser
import Foundation
import PageScripts
import ScriptEngineInterface

/// An iframe's document, once the page has its markup: parsed into the window its navigation
/// makes, its scripts run there as the page's own are, then `DOMContentLoaded` and `load` in
/// the window and the iframe's `load`.
@MainActor
struct FrameDocument {
  let html: String

  /// The document's URL.
  let url: String

  /// The URL its scripts' `src` resolve against when they are read from the checkout.
  let baseURL: String

  /// The referrer policy its response's `Referrer-Policy` header gave it, or for a document
  /// with no response of its own, the navigating document's, which its
  /// `<meta name="referrer">` elements replace.
  var referrerPolicy = ""

  /// Its referrer: the referrer its navigation's request went out with, or the empty string
  /// for none, and for a srcdoc document, which no request fetched.
  var referrer = ""

  /// Its Content Security Policies: those its response delivered, or those it inherited.
  var policies: (any DocumentPolicies)?

  /// Loads the document into the window `navigation` makes, then finishes the navigation.
  /// A navigation abandoned since only finishes. The window's own script errors are its
  /// window's: the harness of the page does not see them. Nor does it see the window's own
  /// `testharnessreport.js`, which is not run, so that only the page reports results.
  /// `frames`, the run's, gives the window what its own requests, frames, and scripts go
  /// through. A document whose response may not be framed there loads as an error document
  /// instead: an empty one with an opaque origin.
  func load(into navigation: FrameNavigation, of frames: PageFrames) {
    guard let window = navigation.makeWindow() else { return navigation.finish() }
    let sandboxesOrigin = navigation.sandboxesOrigin || policies?.sandboxesOrigin == true
    let origin = URLOrigin.origin(
      of: originURL, isSandboxed: sandboxesOrigin, urls: window.host.urls)
    if allowsFraming(in: window, origin: origin) {
      load(into: window, origin: origin, of: frames)
    } else {
      FrameDocument(html: "", url: url, baseURL: baseURL)
        .load(into: window, origin: .opaque(OpaqueOriginID()), of: frames)
    }
    navigation.finish()
  }

  /// Whether the document's response lets the documents `window` is framed in frame it.
  private func allowsFraming(in window: FrameWindow, origin: DocumentOrigin?) -> Bool {
    policies?.allowsFraming(
      at: url, origin: origin ?? .opaque(OpaqueOriginID()),
      ancestorOrigins: window.host.ancestorOrigins) ?? true
  }

  private func load(into window: FrameWindow, origin: DocumentOrigin?, of frames: PageFrames) {
    window.host.referrer = referrer
    frames.connect(window.host, policies: policies)
    let policy = PageScriptPolicy(checking: policies?.scriptPolicy)
    let page = scriptPage(of: frames.page)
    let scripts = ((try? PageScriptFiles(page: page).sources(for: html)) ?? [:])
      .filter { !$0.value.url.hasSuffix(PageScriptFiles.reportPath) }
    var runner = DocumentScripts(
      runner: PageScriptRunner(
        realm: window.realm, documentURL: url, externalScripts: scripts, reportError: { _ in },
        allowsInlineScript: { [host = window.host] in
          policy.allowsInline($0, text: $1, isParserInserted: true, in: $2, reportingTo: host)
        },
        document: window.host),
      aboutBaseURL: url == "about:srcdoc" ? baseURL : nil,
      origin: origin, host: window.host, referrerPolicy: referrerPolicy, documentURL: url,
      policy: policy,
      fetches: frames.scriptFetches(for: page))
    var tree = DocumentTree()
    let document = markup.parse(html, into: &tree, scripts: &runner)
    tree.dom.setURL(url, of: document)
    runner.prepare(document, in: &tree)
    // No script may have run to name it, and the end of parsing fires events at it.
    window.host.document = document
    runner.runner.finishParsing(in: &tree)
    window.host.tree = tree
    window.host.finishLoading()
  }

  /// How the document is parsed: by its URL's extension, as wptserve's content type for the
  /// file makes a browser parse it, so a `.xhtml` document is XML; a srcdoc document is HTML.
  private var markup: PageMarkup { PageMarkup(path: URL(string: url)?.path() ?? "") }

  /// The URL whose origin the document has: its own, or for a srcdoc document, its parent's,
  /// which the page's URL stands for here.
  private var originURL: String { url == "about:srcdoc" ? baseURL : url }

  /// The page whose files the document's scripts are read from: the one at `baseURL`, on
  /// the same checkout as `page`.
  private func scriptPage(of page: TestharnessPage) -> TestharnessPage {
    guard let base = URL(string: baseURL), let scheme = base.scheme, let host = base.host()
    else { return page }
    let port = base.port.map { ":\($0)" } ?? ""
    let path = String(base.path(percentEncoded: false).dropFirst())
    return TestharnessPage(
      path: path, root: page.root, resources: page.resources, origin: "\(scheme)://\(host)\(port)")
  }
}
