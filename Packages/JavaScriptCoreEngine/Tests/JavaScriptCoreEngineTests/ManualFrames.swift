import DOM
import DocumentParser
import ScriptEngineInterface

/// The page's frame loading as a test drives it: it keeps each source and its navigation
/// until the test loads it with `load(_:page:script:)`.
@MainActor
final class ManualFrames: FrameLoading {
  private(set) var sources: [FrameSource] = []
  private(set) var navigations: [FrameNavigation] = []

  func loadFrame(_ source: FrameSource, navigation: FrameNavigation) {
    sources.append(source)
    navigations.append(navigation)
  }

  /// Loads the navigation at `index` as a page would: parses the fixture `page` into its
  /// window with the URL `url`, runs the fixture `script` there, then finishes it.
  /// The document has `origin`, or an opaque one of its own. `prepare` changes the window's
  /// host before it has the document. Returns whether the navigation still had a window to
  /// load.
  @discardableResult
  func load(
    _ index: Int, page: String, url: String, script: String, origin: DocumentOrigin? = nil,
    prepare: (DocumentHost) -> Void = { _ in }
  ) throws(ScriptError) -> Bool {
    let navigation = navigations[index]
    guard let window = navigation.makeWindow() else {
      navigation.finish()
      return false
    }
    prepare(window.host)
    var tree = DocumentTree()
    let document = tree.parseDocument(Fixture.page(page))
    tree.dom.setURL(url, of: document)
    if let origin { tree.dom.setOrigin(origin, of: document) }
    window.host.tree = tree
    window.host.document = document
    try window.realm.runClassicScript(Fixture.script(script, startLine: 1))
    navigation.finish()
    return true
  }
}
