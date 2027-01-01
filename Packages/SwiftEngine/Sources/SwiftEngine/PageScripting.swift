import Cookies
import DOM
import DocumentLoader
import DocumentParser
import Fetch
import PageFetching
import PageScripts
import PageStyle
import ScriptEngineInterface
import Style
import Typesetting

/// Runs a fetched document's scripts: fetches its external scripts, makes a window realm,
/// and parses the document again with its scripts running at their `</script>`, where they
/// read and change it as far as it is parsed.
///
/// A document without `script` or `noscript` elements is returned as it was.
@MainActor
struct PageScripting {
  let engine: any PageScriptEngine
  let fetcher: ScriptFetcher

  /// Measures text for the font-relative lengths of the styles the scripts read.
  let textMeasurer: any TextMeasuring

  /// Where `document.cookie` reads and writes; without one it reads "" and ignores writes.
  var cookieStore: (any SynchronousCookieStore)?

  /// What the scripts' `fetch()` and `XMLHttpRequest` go through; without one a page has none.
  var requestFetcher: Fetcher?

  /// The document as its scripts left it, and the document they can still run in, when it has
  /// any.
  struct Result {
    var document: LoadedDocument
    var live: LiveDocument?
  }

  /// `environment` is what the document will be styled for, which its scripts read, with the
  /// stylesheets `loadingStylesheets` waits for. Each script sees those of them that are before
  /// it in the document, since the rest are not parsed yet.
  func run(
    _ fetched: FetchedDocument, environment: MediaEnvironment,
    loadingStylesheets: @Sendable () async -> LoadedStylesheets = { LoadedStylesheets() }
  ) async -> Result {
    var document = fetched.document
    guard Self.needsScripting(document) else { return Result(document: document) }
    async let stylesheets = loadingStylesheets()
    let sources = ExternalScripts.sources(in: document.tree, document: document.document)
    let scripts = await fetcher.scripts(
      sources, baseURL: document.url, fallbackEncoding: document.encoding,
      client: fetched.client)
    let policy = DocumentInlinePolicy(cspList: fetched.client.cspList)
    let computedStyle = PageComputedStyle(
      environment: environment, policy: policy, textMeasurer: textMeasurer)
    let timers = PageTimers()
    computedStyle.stylesheets = await stylesheets
    let tasks = PageTasks()
    let pageFetcher = requestFetcher.map {
      PageFetcher(fetcher: $0, client: fetched.client, runTask: tasks.run)
    }
    let webSockets = requestFetcher.map {
      PageWebSockets(fetcher: $0, client: fetched.client)
    }
    let host = documentHost(
      policy: policy, computedStyle: computedStyle, timers: timers, fetcher: pageFetcher)
    host.webSockets = webSockets
    let realm = engine.makeWindowRealm(console: ConsoleLog.write, document: host)
    let runner = PageScriptRunner(
      realm: realm,
      documentURL: document.url.serialized,
      externalScripts: scripts,
      reportError: ConsoleLog.report,
      allowsInlineScript: { element, text, tree in
        policy.allowsScript(element, text: text, in: tree)
      },
      document: host
    )
    var scriptsRunning = SecondParseScripts(runner: runner, loaded: document)
    let text = fetched.text
    var tree = DocumentTree()
    let node = TimingLog.measure("Parse with scripts of \(document.url.serialized)") {
      tree.parseDocument(text, isScriptingEnabled: true, scripts: &scriptsRunning)
    }
    // A document with only `noscript` elements has run none.
    scriptsRunning.prepare(node, in: &tree)
    scriptsRunning.runner.finishParsing(in: &tree)
    document.tree = tree
    document.document = node
    return Result(
      document: document,
      live: LiveDocument(
        document, realm: realm, host: host, computedStyle: computedStyle, timers: timers,
        tasks: tasks))
  }

  /// Whether parsing with scripts would change anything: there is a script to run, or a
  /// `noscript` element, whose contents a page with scripting enabled does not show.
  static func needsScripting(_ document: LoadedDocument) -> Bool {
    let dom = document.tree.dom
    return dom.descendants(of: document.document).contains {
      dom.localName(of: $0) == "script" || dom.localName(of: $0) == "noscript"
    }
  }
}
