import ConformanceRunner
import DOM
import DocumentParser
import Foundation
import PageScripts
import ScriptEngineInterface

/// One web-platform-tests testharness.js page, read from a checkout and run as a browser
/// would run it: parsed by `DocumentParser`, its scripts run by `PageScripts` in a realm of
/// the engine given, judged by upstream's own `testharness.js`.
///
/// Scripts are read from files: a `src` that starts with `/` from `root`, any other relative
/// to the page. `/resources/testharnessreport.js` is this package's, which reports the
/// results back. Nothing is served, so a page that needs a test server does not work yet.
public struct TestharnessPage: Sendable {
  /// The page's path in the checkout, such as `css/selectors/has-basic.html`.
  public let path: String

  /// The checkout's root folder: where `/` is.
  public let root: URL

  /// Where `/resources/` is, when it is not in `root`: a checkout's `resources` folder, for
  /// pages kept outside the checkout.
  public let resources: URL?

  /// The origin a page's URL is given unless its caller says otherwise, as web-platform-tests'
  /// server names it.
  public static let origin = "http://web-platform.test:8000"

  /// The server's HTTPS origin, for a page that needs a secure context: a `.https.` file.
  public static let secureOrigin = "https://web-platform.test:8443"

  /// The origin this page's URL is given.
  public let origin: String

  /// How long a page may run, in virtual milliseconds: longer than the harness's own
  /// timeout for a long test, so the harness times out first.
  public static let timeLimit = 300_000

  /// The wall clock a test gives the page's run in place of the real one; nil for the real one.
  let wallClock: (any PageWallClock)?

  public init(path: String, root: URL, resources: URL? = nil, origin: String = Self.origin) {
    self.init(path: path, root: root, resources: resources, origin: origin, wallClock: nil)
  }

  init(
    path: String, root: URL, resources: URL? = nil, origin: String = Self.origin,
    wallClock: (any PageWallClock)?
  ) {
    self.path = path
    self.root = root
    self.resources = resources
    self.origin = origin
    self.wallClock = wallClock
  }

  /// The page's URL, as a browser running the suite would have it. A script test's page is
  /// the one the server wraps it in.
  public var url: String {
    guard ScriptTestPage.isScriptTest(path) else { return origin + "/" + path }
    return origin + "/" + ScriptTestPage(path: path, source: "").pagePath
  }

  /// How the page's file is parsed: as XML for a `.xht`, `.xhtml`, or `.xml` file, else HTML.
  var markup: PageMarkup { PageMarkup(path: path) }

  /// The page's markup: the file, or for a script test the page the server wraps it in.
  func html() throws -> String {
    let text = try String(contentsOf: root.appending(path: path), encoding: .utf8)
    guard ScriptTestPage.isScriptTest(path) else {
      return ServerSubstitutions.served(text, at: url)
    }
    return ScriptTestPage(path: path, source: text).html
  }

  /// Runs the page to the harness's completion, or until nothing is left to run.
  @MainActor
  public func run(
    engine: any PageScriptEngine,
    selectors: any SelectorParsing,
    computedStyle: any ComputedStyleReading,
    headerRules: (any FetchHeaderRules)? = nil,
    urls: (any URLParsing)? = nil,
    urlPatterns: (any URLPatternCompiling)? = nil,
    forms: (any FormEntryEncoding)? = nil,
    mimeTypes: (any MIMETypeParsing)? = nil,
    encodings: (any TextEncodings)? = nil,
    base64: (any Base64Encoding)? = nil,
    styleDeclarations: (any StyleDeclarationParsing)? = nil,
    baseURLs: (any DocumentBaseURLs)? = nil,
    trustedTypes: (any TrustedTypesEnforcement)? = nil,
    policyDelivery: (any ContentSecurityPolicyDelivery)? = nil,
    eventHandlerAttributes: (any EventHandlerAttributeChecking)? = nil,
    inlineStyles: (any InlineStyleChecking)? = nil,
    sanitizing: (any HTMLSanitizing)? = nil,
    webSockets: (any WebSocketConnecting)? = nil,
    windowGeometry: (any WindowGeometryReading)? = nil,
    scriptPolicy: (any ScriptPolicyChecking)? = nil
  ) throws -> TestharnessResults {
    let html = try html()
    let scripts = try PageScriptFiles(page: self).sources(for: html)
    let timers = VirtualTimers()
    let policy = PageScriptPolicy(checking: scriptPolicy)
    let frames = PageFrames(page: self, timers: timers, policy: policy)
    let host = DocumentHost(
      selectors: selectors, computedStyle: computedStyle, timers: timers,
      headerRules: headerRules, urls: urls, urlPatterns: urlPatterns, forms: forms,
      mimeTypes: mimeTypes, encodings: encodings, base64: base64,
      styleDeclarations: styleDeclarations, frames: frames,
      scripts: PageScriptElements(page: self, timers: timers, policy: policy), baseURLs: baseURLs,
      trustedTypes: trustedTypes, policyDelivery: policyDelivery,
      eventHandlerAttributes: eventHandlerAttributes, inlineStyles: inlineStyles,
      sanitizing: sanitizing, webSockets: webSockets, windowGeometry: windowGeometry)
    let run = PageRun(url: url, engine: engine, host: host)
    // Weak: the run keeps the host, which keeps the timers, and a cycle would keep the realm
    // and its JavaScript heap after the run (#2878).
    timers.onAdvance = { [weak run] in run?.advanceClock(to: $0) }
    var tree = run.parse(html, as: markup, scripts: scripts, policy: policy)
    host.lending(&tree) {
      run.fireLoadEvents(waitingFor: frames)
      timers.run(until: { run.isFinished }, limit: Self.timeLimit)
    }
    return run.results
  }

  /// Runs the page to the harness's completion, or until nothing is left to run, with its
  /// `fetch()` going to `fetcher`, its `cookieStore`, when given, to `cookieStore`, and its
  /// `document.cookie`, when given, to `documentCookies`, which answers at once. An
  /// answer runs as soon as it comes: the virtual clock does not move while a fetch or a
  /// cookie call is waiting for one, except to fire a timer due within a few milliseconds.
  /// `referrerPolicy` is the policy the page's response's `Referrer-Policy` header gives its
  /// policy container, which its srcdoc documents inherit (#2413); the fetcher applies it to
  /// the page's own requests. `images`, when given, decodes what its `img` elements fetch.
  /// `baseURLs`, when given, answers the document base URL its URLs resolve against.
  /// `trustedTypes`, when given, answers its Content Security Policy checks for Trusted Types,
  /// and `policyDelivery` whether its documents' policies came in a header, for nonce hiding.
  /// `eventHandlerAttributes`, when given, checks its event handler content attributes against
  /// their Content Security Policy, and `inlineStyles` its inline styles.
  /// `sanitizing`, when given, configures its `Sanitizer` objects. `webSockets`, when given,
  /// connects its `WebSocket` objects. `windowGeometry`, when given, is its window's viewport,
  /// frame, and screen. `scriptPolicy`, when given, checks its documents' scripts against
  /// their Content Security Policy, and `requestPolicy` the other requests its window makes.
  @MainActor
  public func run(
    engine: any PageScriptEngine,
    selectors: any SelectorParsing,
    computedStyle: any ComputedStyleReading,
    headerRules: (any FetchHeaderRules)? = nil,
    urls: (any URLParsing)? = nil,
    urlPatterns: (any URLPatternCompiling)? = nil,
    forms: (any FormEntryEncoding)? = nil,
    mimeTypes: (any MIMETypeParsing)? = nil,
    encodings: (any TextEncodings)? = nil,
    base64: (any Base64Encoding)? = nil,
    cookieStore: (any PageCookieStoreAccess)? = nil,
    documentCookies: (any DocumentCookieAccess)? = nil,
    styleDeclarations: (any StyleDeclarationParsing)? = nil,
    images: (any ImageDecoding)? = nil,
    baseURLs: (any DocumentBaseURLs)? = nil,
    trustedTypes: (any TrustedTypesEnforcement)? = nil,
    policyDelivery: (any ContentSecurityPolicyDelivery)? = nil,
    eventHandlerAttributes: (any EventHandlerAttributeChecking)? = nil,
    inlineStyles: (any InlineStyleChecking)? = nil,
    sanitizing: (any HTMLSanitizing)? = nil,
    webSockets: (any WebSocketConnecting)? = nil,
    windowGeometry: (any WindowGeometryReading)? = nil,
    scriptPolicy: (any ScriptPolicyChecking)? = nil,
    requestPolicy: (any RequestPolicyChecking)? = nil,
    testDriver: (any TestDriving)? = nil,
    referrerPolicy: String = "",
    fetcher: any ResourceFetching
  ) async throws -> TestharnessResults {
    let html = try html()
    let driver = testDriver.map { PageTestDriver(driver: $0, url: url) }
    let scripts = try PageScriptFiles(page: self).sources(
      for: html, drivesTestDriver: driver != nil)
    let timers = VirtualTimers()
    let fetches = PageFetches(fetcher: fetcher, wallClock: wallClock)
    let policedFetches = requestPolicy.map {
      PolicedFetches(checking: $0, fetches: fetches, timers: timers)
    }
    let cookies = cookieStore.map { PageCookies(cookies: $0, wallClock: wallClock) }
    let policy = PageScriptPolicy(checking: scriptPolicy)
    let frames = PageFrames(
      page: self, timers: timers, fetches: fetches, policedFetches: policedFetches, policy: policy)
    let scriptElements = PageScriptElements(
      page: self, timers: timers, fetches: fetches, policy: policy)
    let host = DocumentHost(
      selectors: selectors, computedStyle: computedStyle, timers: timers,
      headerRules: headerRules, urls: urls, urlPatterns: urlPatterns,
      fetcher: policedFetches ?? fetches, forms: forms, mimeTypes: mimeTypes, encodings: encodings,
      base64: base64,
      cookieStore: cookies, documentCookies: documentCookies,
      styleDeclarations: styleDeclarations, frames: frames, scripts: scriptElements, images: images,
      baseURLs: baseURLs, trustedTypes: trustedTypes, policyDelivery: policyDelivery,
      eventHandlerAttributes: eventHandlerAttributes, inlineStyles: inlineStyles,
      sanitizing: sanitizing, webSockets: webSockets, windowGeometry: windowGeometry)
    policedFetches?.host = host
    let run = PageRun(url: url, engine: engine, host: host, testDriver: driver)
    if let wallClock { run.follow(wallClock) }
    let offset = PageClockOffset()
    // Weak: the run keeps the host, which keeps the timers and the fetches, which keep the
    // offset, and a cycle would keep the realm and its JavaScript heap after the run (#2878).
    offset.onChange = { [weak run] in run?.advanceClock(to: $0) }
    timers.onAdvance = { offset.timersSkipped(to: $0) }
    fetches.onWaited = { offset.waitedForNetwork($0) }
    cookies?.onWaited = { offset.waitedForNetwork($0) }
    // The host keeps the tree from here on: answers come between awaits, where no one else
    // could lend it.
    host.tree = run.parse(
      html, as: markup, scripts: scripts, referrerPolicy: referrerPolicy, policy: policy)
    run.fireLoadEvents(waitingFor: frames)
    while !run.isFinished {
      if let driver, driver.isBusy {
        if let answer = await driver.nextAnswer() { run.settle(answer) }
        continue
      }
      guard await runNextTask(timers: timers, fetches: fetches, cookies: cookies) else { break }
    }
    return run.results
  }

  /// Runs the page's next task: a cookie change or a cookie call's answer, then a fetch's
  /// answer that has come, then a timer already due, then, waiting for it, a fetch's answer,
  /// or the next timer when it is due within a few milliseconds and the answer is slow, and
  /// only when no fetch is waiting, the next timer, moving the clock. False when nothing is
  /// left to run.
  @MainActor
  private func runNextTask(
    timers: VirtualTimers,
    fetches: PageFetches,
    cookies: PageCookies?
  ) async -> Bool {
    cookies?.reportChanges()
    if let cookies, cookies.isBusy {
      await cookies.deliverNext()
    } else if fetches.hasAnswer {
      await fetches.deliverNext()
    } else if timers.fireDue() {
      // Lets an answer that has come reach the page's fetches before the next task.
      if fetches.isBusy { await fetches.yieldToAnswers() }
    } else if fetches.isBusy {
      let deadline = timers.deadlineWhileWaiting()
      let answered = await fetches.deliverNext(until: deadline)
      if !answered, deadline != nil { _ = timers.fireNext(limit: Self.timeLimit) }
    } else {
      return timers.fireNext(limit: Self.timeLimit)
    }
    return true
  }

  /// "The end" of parsing, for the events a test page waits on: `DOMContentLoaded` at the
  /// document, then `load` at the window. The engine does not fire its own events yet
  /// (issue 421), so the page glue fires them as a script.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#the-end
  static let loadEvents = domContentLoaded + windowLoad

  /// `DOMContentLoaded`, which comes as soon as parsing ends.
  static let domContentLoaded = """
    document.dispatchEvent(new Event("DOMContentLoaded", { bubbles: true }));

    """

  /// The window's `load`, which waits for the document's iframes to load.
  static let windowLoad = """
    window.dispatchEvent(new Event("load"));
    """
}
