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

  /// The origin the page's URL is given, as web-platform-tests' server names it.
  public static let origin = "http://web-platform.test:8000"

  /// How long a page may run, in virtual milliseconds: longer than the harness's own
  /// timeout for a long test, so the harness times out first.
  public static let timeLimit = 300_000

  public init(path: String, root: URL, resources: URL? = nil) {
    self.path = path
    self.root = root
    self.resources = resources
  }

  /// The page's URL, as a browser running the suite would have it. A script test's page is
  /// the one the server wraps it in.
  public var url: String {
    guard ScriptTestPage.isScriptTest(path) else { return Self.origin + "/" + path }
    return Self.origin + "/" + ScriptTestPage(path: path, source: "").pagePath
  }

  /// The page's markup: the file, or for a script test the page the server wraps it in.
  func html() throws -> String {
    let text = try String(contentsOf: root.appending(path: path), encoding: .utf8)
    guard ScriptTestPage.isScriptTest(path) else { return text }
    return ScriptTestPage(path: path, source: text).html
  }

  /// Runs the page to the harness's completion, or until nothing is left to run.
  @MainActor
  public func run(
    engine: any PageScriptEngine,
    selectors: any SelectorParsing,
    computedStyle: any ComputedStyleReading,
    headerRules: (any FetchHeaderRules)? = nil,
    urls: (any URLParsing)? = nil
  ) throws -> TestharnessResults {
    let html = try html()
    let scripts = try PageScriptFiles(page: self).sources(for: html)
    let timers = VirtualTimers()
    let host = DocumentHost(
      selectors: selectors, computedStyle: computedStyle, timers: timers,
      headerRules: headerRules, urls: urls)
    var reported: ReportedResults?
    var errors: [ScriptError] = []
    let realm = engine.makeWindowRealm(
      console: { message in
        if reported == nil { reported = ReportedResults(line: message.text) }
      },
      document: host)
    var runner = PageScriptRunner(
      realm: realm, documentURL: url, externalScripts: scripts,
      reportError: { errors.append($0) }, document: host)
    var tree = DocumentTree()
    _ = tree.parseDocument(html, isScriptingEnabled: true, scripts: &runner)
    runner.finishParsing(in: &tree)
    host.lending(&tree) {
      do throws(ScriptError) {
        try realm.runClassicScript(ScriptSource(text: Self.loadEvents, url: url))
      } catch {
        errors.append(error)
      }
      timers.run(until: { reported != nil }, limit: Self.timeLimit)
    }
    return TestharnessResults(
      harnessStatus: reported.flatMap { TestharnessResults.HarnessStatus(rawValue: $0.status) },
      harnessMessage: reported?.message, subtests: reported?.subtests ?? [], scriptErrors: errors)
  }

  /// "The end" of parsing, for the events a test page waits on: `DOMContentLoaded` at the
  /// document, then `load` at the window. The engine does not fire its own events yet
  /// (issue 421), so the page glue fires them as a script.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#the-end
  static let loadEvents = """
    document.dispatchEvent(new Event("DOMContentLoaded", { bubbles: true }));
    window.dispatchEvent(new Event("load"));
    """
}
