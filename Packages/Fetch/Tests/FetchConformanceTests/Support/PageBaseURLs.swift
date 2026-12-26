import DOM
import HTMLElements
import ScriptEngineInterface

/// `HTMLElements`' document base URL, from the document's first `base` element with an
/// `href`, as a page's URLs resolve against it through `ScriptEngineInterface`'s seam, for the
/// pages run through `WPTTestharness`.
@MainActor
final class PageBaseURLs: DocumentBaseURLs {
  func baseURL(of node: NodeID, in tree: DOMTree) -> String {
    tree.baseURL(of: node).serialized
  }
}
