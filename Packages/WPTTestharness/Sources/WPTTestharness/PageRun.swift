import DocumentParser
import PageScripts
import ScriptEngineInterface

/// One run of a test page: its realm, its host, and what its scripts reported and threw so
/// far.
@MainActor
final class PageRun {
  let host: DocumentHost
  private let url: String
  private var realm: (any ScriptRealm)?
  private var reported: ReportedResults?
  private var errors: [ScriptError] = []

  /// `testDriver`, when given, takes the commands the page's `test_driver` sends.
  init(
    url: String, engine: any PageScriptEngine, host: DocumentHost,
    testDriver: PageTestDriver? = nil
  ) {
    self.url = url
    self.host = host
    realm = engine.makeWindowRealm(
      console: { [weak self] message in
        if let command = TestDriverCommand(line: message.text) {
          testDriver?.perform(command)
          return
        }
        guard let self, reported == nil else { return }
        reported = ReportedResults(line: message.text)
      },
      document: host)
    runHarnessScript(PageClock.install)
  }

  /// Runs the script that settles a `test_driver` command's promise, as a task.
  func settle(_ answer: String) {
    runHarnessScript(answer)
  }

  /// Moves the clock the page reads to `milliseconds` past its start, as its timers have.
  func advanceClock(to milliseconds: Int) {
    runHarnessScript(PageClock.skip(to: milliseconds))
  }

  /// Has the page read `wallClock` in place of the real wall clock, from now on.
  func follow(_ wallClock: any PageWallClock) {
    runHarnessScript(PageClock.setWallClock(to: wallClock.millisecondsSince1970))
    wallClock.onMove = { [weak self, weak wallClock] in
      guard let self, let wallClock else { return }
      runHarnessScript(PageClock.setWallClock(to: wallClock.millisecondsSince1970))
    }
  }

  private func runHarnessScript(_ text: String) {
    do throws(ScriptError) {
      try realm?.runClassicScript(ScriptSource(text: text, url: url))
    } catch {
      errors.append(error)
    }
  }

  /// Whether the harness has reported its results.
  var isFinished: Bool { reported != nil }

  /// Parses `html` as `markup` says, running its scripts, and returns the tree.
  /// `referrerPolicy` is the one the page's response gave its policy container, which its
  /// `<meta name="referrer">` elements replace. `policy` checks its scripts against its
  /// Content Security Policy. Its external scripts are fetched through `fetches`, or are all
  /// in `scripts` when that is nil.
  func parse(
    _ html: String, as markup: PageMarkup, scripts: [String: ScriptSource],
    referrerPolicy: String = "", policies: (any DocumentPolicies)? = nil,
    fetches: ParserScriptFetches? = nil
  ) -> DocumentTree {
    guard let realm else { return DocumentTree() }
    let policy = PageScriptPolicy(checking: policies?.scriptPolicy)
    var runner = DocumentScripts(
      runner: PageScriptRunner(
        realm: realm, documentURL: url, externalScripts: scripts,
        reportError: { [weak self] in self?.errors.append($0) },
        allowsInlineScript: { [host = self.host] in
          policy.allowsInline($0, text: $1, isParserInserted: true, in: $2, reportingTo: host)
        },
        document: host),
      aboutBaseURL: nil,
      origin: URLOrigin.origin(
        of: url, isSandboxed: policies?.sandboxesOrigin == true, urls: host.urls),
      host: host, referrerPolicy: referrerPolicy, documentURL: url, policy: policy,
      fetches: fetches)
    var tree = DocumentTree()
    let document = markup.parse(html, into: &tree, scripts: &runner)
    runner.prepare(document, in: &tree)
    runner.runner.finishParsing(in: &tree)
    return tree
  }

  /// Completes the document and fires `load` once `frames` has loaded every iframe's
  /// document, with the host holding the tree.
  ///
  /// https://html.spec.whatwg.org/multipage/parsing.html#the-end
  func finishLoading(waitingFor frames: PageFrames) {
    frames.whenIdle { [weak self] in self?.host.finishLoading() }
  }

  var results: TestharnessResults {
    TestharnessResults(
      harnessStatus: reported.flatMap { TestharnessResults.HarnessStatus(rawValue: $0.status) },
      harnessMessage: reported?.message, subtests: reported?.subtests ?? [], scriptErrors: errors)
  }
}
