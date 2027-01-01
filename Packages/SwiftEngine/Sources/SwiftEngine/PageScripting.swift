import DOM
import DocumentLoader
import DocumentParser
import PageScripts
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

  /// The document as its scripts left it, and the realm they ran in.
  struct Result {
    var document: LoadedDocument
    var realm: (any ScriptRealm)?
  }

  /// `environment` is what the document will be styled for, which its scripts read.
  func run(_ fetched: FetchedDocument, environment: MediaEnvironment) async -> Result {
    var document = fetched.document
    guard Self.needsScripting(document) else { return Result(document: document, realm: nil) }
    let sources = ExternalScripts.sources(in: document.tree, document: document.document)
    let scripts = await fetcher.scripts(
      sources, baseURL: document.url, fallbackEncoding: document.encoding,
      client: fetched.client)
    let policy = DocumentInlinePolicy(cspList: fetched.client.cspList)
    let host = documentHost(policy: policy, environment: environment)
    let realm = engine.makeWindowRealm(console: ConsoleLog.write, document: host)
    var runner = PageScriptRunner(
      realm: realm,
      documentURL: document.url.serialized,
      externalScripts: scripts,
      reportError: ConsoleLog.report,
      allowsInlineScript: { element, text, tree in
        policy.allowsScript(element, text: text, in: tree)
      },
      document: host
    )
    let text = fetched.text
    var tree = DocumentTree()
    let node = TimingLog.measure("Parse with scripts of \(document.url.serialized)") {
      tree.parseDocument(text, isScriptingEnabled: true, scripts: &runner)
    }
    runner.finishParsing(in: &tree)
    document.tree = tree
    document.document = node
    return Result(document: document, realm: realm)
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
