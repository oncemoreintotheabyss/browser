import Foundation
import ScriptEngineInterface

/// The documents of a test page's iframes, loaded as the page itself is: fetched through the
/// run's fetcher when it has one (wptserve), or read from the checkout as the server would
/// serve them when it does not. Each one loads as a task of the page's run (a fetch's answer,
/// or a timer due now), so the harness waits for it.
///
/// One run has one of these, which counts and orders every document's frames; each document
/// asks it through a `DocumentFrames` of its own, which `connect(_:policies:)` gives its host.
@MainActor
final class PageFrames {
  let page: TestharnessPage
  private let timers: any TimerScheduling
  private let fetches: PageFetches?

  init(page: TestharnessPage, timers: any TimerScheduling, fetches: PageFetches? = nil) {
    self.page = page
    self.timers = timers
    self.fetches = fetches
  }

  /// Gives the host of one of the run's documents what its requests, its frames, and the
  /// scripts its scripts insert go through, each checked against `policies`, the document's
  /// Content Security Policies, and the services that answer for those policies.
  func connect(_ host: DocumentHost, policies: (any DocumentPolicies)?) {
    policies?.setServices(of: host)
    var policedFetches: PolicedFetches?
    if let fetches, let checking = policies?.requestPolicy {
      policedFetches = PolicedFetches(
        checking: checking, fetches: fetches, timers: timers, host: host)
    }
    host.fetcher = policedFetches ?? fetches
    host.frames = DocumentFrames(
      frames: self, policies: policies, policedFetches: policedFetches, host: host)
    host.scripts = PageScriptElements(
      page: page, timers: timers, fetches: fetches,
      policy: PageScriptPolicy(checking: policies?.scriptPolicy))
  }

  /// What fetches the external scripts in the markup of a document at `page`; nil when the
  /// run has no fetcher, and they are read from the checkout.
  func scriptFetches(for page: TestharnessPage) -> ParserScriptFetches? {
    fetches.map { ParserScriptFetches(fetches: $0, origin: page.origin) }
  }

  /// How many documents are still to load.
  private var pending = 0
  private var idleActions: [@MainActor () -> Void] = []

  /// Runs `action` once no document is left to load: now, or after the last one loads.
  func whenIdle(_ action: @escaping @MainActor () -> Void) {
    guard pending > 0 else { return action() }
    idleActions.append(action)
  }

  /// The most documents one run loads. Each takes a window of its own, a few megabytes, and a
  /// page that navigates a frame again at each load would otherwise make them until memory
  /// runs out: a document past the limit never loads, so the page's test times out instead.
  static let maximumLoads = 200
  private var loads = 0

  /// The markup of the page's own document, fetched as a navigation, which counts as one of
  /// the run's loads; empty for a network error, or when the run has no fetcher. The request
  /// has no client: no document sent it.
  func fetchPage() -> String {
    loads += 1
    let request = ResourceRequest(
      url: page.url, mode: "navigate", credentials: "include", destination: "document")
    guard let response = fetches?.fetchSynchronously(request) else { return "" }
    return String(decoding: response.body, as: UTF8.self)
  }

  /// A document's policies, given its response's headers.
  typealias PoliciesOfResponse = @MainActor ([HeaderEntry]) -> (any DocumentPolicies)?

  /// Loads the document `source` names, for a frame of a document whose policies are checked
  /// in `policedFetches`. `policies` gives the new document's own.
  func load(
    _ source: FrameSource, navigation: FrameNavigation, policies: @escaping PoliciesOfResponse,
    policedFetches: PolicedFetches?
  ) {
    loads += 1
    guard loads <= Self.maximumLoads else { return }
    pending += 1
    switch source {
    case .srcdoc(let markup):
      // A srcdoc document's relative URLs resolve against its parent's base URL, which the
      // page's own URL stands for here.
      // A srcdoc document's policy container is a clone of its parent's.
      let document = FrameDocument(
        html: markup, url: "about:srcdoc", baseURL: page.url,
        referrerPolicy: navigation.client?.referrerPolicy ?? "", policies: policies([]))
      runAsTask { self.load(document, into: navigation) }
    case .url(let url):
      if let fetches {
        let fetch = Self.fetch(for: navigation, fetches: fetches, policedFetches: policedFetches)
        fetch(Self.request(for: url, navigation: navigation)) { [weak self] response in
          let document = Self.document(
            at: url, response: response, navigation: navigation, policies: policies)
          self?.load(document, into: navigation)
        }
      } else {
        let document = FrameDocument(
          html: page.servedFile(at: url) ?? "", url: url, baseURL: url,
          policies: policies(page.servedHeaders(at: url)))
        runAsTask { self.load(document, into: navigation) }
      }
    }
  }

  private typealias Fetch =
    (ResourceRequest, @escaping @MainActor (ResourceResponse?) -> Void) -> Void

  /// Where the navigation's request goes. Auxiliary windows' documents load in the order the
  /// windows were opened, and iframes' in the order they were requested, so a page whose
  /// result depends on the order gives the same one on every run.
  private static func fetch(
    for navigation: FrameNavigation, fetches: PageFetches, policedFetches: PolicedFetches?
  ) -> Fetch {
    navigation.destination == "document"
      ? fetches.fetchInRequestOrder
      : policedFetches?.fetchInRequestOrder ?? fetches.fetchInRequestOrder
  }

  /// The request for the document, as a navigation makes it: destination "iframe" for an
  /// iframe's, or "document" for an auxiliary window's, from the document that navigates. Its
  /// referrer policy is the navigation's, which a hyperlink sets, and it posts what a form's
  /// submission gave.
  private static func request(
    for url: String, navigation: FrameNavigation
  ) -> ResourceRequest {
    let post = navigation.post
    return ResourceRequest(
      method: post == nil ? "GET" : "POST", url: url,
      headers: post.map { [HeaderEntry(name: "Content-Type", value: $0.contentType)] } ?? [],
      body: post?.body, mode: "navigate", credentials: "include",
      referrerPolicy: navigation.referrerPolicy, blobURLEntry: navigation.blobURLEntry,
      destination: navigation.destination, client: navigation.client)
  }

  /// The document of `response`. A network error gives an empty document, as a browser's error
  /// page would. Its referrer is the one its request went out with, and its policy container
  /// is its response's, or for a URL that has none to deliver one, the navigating document's.
  private static func document(
    at url: String, response: ResourceResponse?, navigation: FrameNavigation,
    policies: PoliciesOfResponse
  ) -> FrameDocument {
    let location = response?.url ?? url
    let headers = response?.headers ?? []
    let referrerPolicies = headers.filter { $0.name.lowercased() == "referrer-policy" }
    let referrerPolicy =
      FrameSource.url(url).inheritsPolicies
      ? navigation.client?.referrerPolicy ?? ""
      : DocumentReferrerPolicy.fromHeader(referrerPolicies.map(\.value))
    return FrameDocument(
      html: response.map { String(decoding: $0.body, as: UTF8.self) } ?? "", url: location,
      baseURL: location, referrerPolicy: referrerPolicy,
      referrer: response?.requestReferrer ?? "", policies: policies(headers))
  }

  private func load(_ document: FrameDocument, into navigation: FrameNavigation) {
    document.load(into: navigation, of: self)
    pending -= 1
    guard pending == 0 else { return }
    let actions = idleActions
    idleActions = []
    for action in actions { action() }
  }

  private func runAsTask(_ task: @escaping @MainActor () -> Void) {
    _ = timers.startTimer(timeout: 0, isRepeating: false, fire: task)
  }
}
