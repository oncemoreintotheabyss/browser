import Foundation
import ScriptEngineInterface

/// The documents of a test page's iframes, loaded as the page itself is: fetched through the
/// run's fetcher when it has one (wptserve), or read from the checkout as the server would
/// serve them when it does not. Each one loads as a task of the page's run (a fetch's answer,
/// or a timer due now), so the harness waits for it.
@MainActor
final class PageFrames: FrameLoading {
  private let page: TestharnessPage
  private let timers: any TimerScheduling
  private let fetches: PageFetches?
  private let policedFetches: PolicedFetches?
  private let policy: PageScriptPolicy

  /// `policy` checks each document's scripts against its Content Security Policy, and
  /// `policedFetches`, when given, the navigation of each of the page's iframes against the
  /// page's.
  init(
    page: TestharnessPage, timers: any TimerScheduling, fetches: PageFetches? = nil,
    policedFetches: PolicedFetches? = nil,
    policy: PageScriptPolicy = PageScriptPolicy(checking: nil)
  ) {
    self.page = page
    self.timers = timers
    self.fetches = fetches
    self.policedFetches = policedFetches
    self.policy = policy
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

  func loadFrame(_ source: FrameSource, navigation: FrameNavigation) {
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
        referrerPolicy: navigation.client?.referrerPolicy ?? "")
      runAsTask { self.load(document, into: navigation) }
    case .url(let url):
      if let fetches {
        fetch(url, through: fetches, navigation: navigation)
      } else {
        let document = FrameDocument(html: page.servedFile(at: url) ?? "", url: url, baseURL: url)
        runAsTask { self.load(document, into: navigation) }
      }
    }
  }

  /// Fetches the document as a navigation does: destination "iframe" for an iframe's, or
  /// "document" for an auxiliary window's, from the document that navigates. A network error
  /// loads an empty document, as a browser's error page would. The request's referrer policy
  /// is the navigation's, which a hyperlink sets, and it posts what a form's submission gave.
  /// The document's referrer policy is its response's `Referrer-Policy`, and its referrer the
  /// one its request went out with.
  private func fetch(_ url: String, through fetches: PageFetches, navigation: FrameNavigation) {
    let post = navigation.post
    let request = ResourceRequest(
      method: post == nil ? "GET" : "POST", url: url,
      headers: post.map { [HeaderEntry(name: "Content-Type", value: $0.contentType)] } ?? [],
      body: post?.body, mode: "navigate", credentials: "include",
      referrerPolicy: navigation.referrerPolicy, blobURLEntry: navigation.blobURLEntry,
      destination: navigation.destination, client: navigation.client)
    // Auxiliary windows' documents load in the order the windows were opened, and iframes' in
    // the order they were requested, so a page whose result depends on the order gives the
    // same one on every run.
    let fetch =
      navigation.destination == "document"
      ? fetches.fetchInRequestOrder
      : policedFetches?.fetchInRequestOrder ?? fetches.fetchInRequestOrder
    fetch(request) { [weak self] response in
      let html = response.map { String(decoding: $0.body, as: UTF8.self) } ?? ""
      let location = response?.url ?? url
      let policies = (response?.headers ?? []).filter { $0.name.lowercased() == "referrer-policy" }
      let document = FrameDocument(
        html: html, url: location, baseURL: location,
        referrerPolicy: DocumentReferrerPolicy.fromHeader(policies.map(\.value)),
        referrer: response?.requestReferrer ?? "")
      self?.load(document, into: navigation)
    }
  }

  private func load(_ document: FrameDocument, into navigation: FrameNavigation) {
    document.load(into: navigation, page: page, policy: policy)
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
