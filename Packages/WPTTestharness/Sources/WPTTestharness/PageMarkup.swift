import DOM
import DocumentParser
import Foundation

/// How a page's file is parsed: as HTML, or, when web-platform-tests' server would send it
/// with an XML content type (a `.xht`, `.xhtml`, or `.xml` file), as XML, which is what a
/// browser then does.
struct PageMarkup {
  /// The content type the server sends the file with when it is XML; nil for HTML.
  let xmlContentType: String?

  /// The markup of the file at `path`, by its extension, as wptserve's content types say.
  init(path: String) {
    switch URL(filePath: path).pathExtension {
    case "xht", "xhtml": xmlContentType = "application/xhtml+xml"
    case "xml": xmlContentType = "application/xml"
    default: xmlContentType = nil
    }
  }

  /// Parses `markup` into a new document in `tree`, running no script, and returns the
  /// document: for reading what the page refers to before it runs.
  func parse(_ markup: String, into tree: inout DocumentTree) -> NodeID {
    guard let xmlContentType else { return tree.parseDocument(markup) }
    return tree.parseXMLDocument(markup, contentType: xmlContentType).document
  }

  /// Parses `markup` into a new document in `tree`, with `scripts` running each script as the
  /// parser reaches it, and returns the document.
  func parse(
    _ markup: String,
    into tree: inout DocumentTree,
    scripts: inout some ScriptElementHandling
  ) -> NodeID {
    guard let xmlContentType else {
      return tree.parseDocument(markup, isScriptingEnabled: true, scripts: &scripts)
    }
    return tree.parseXMLDocument(markup, contentType: xmlContentType, scripts: &scripts).document
  }
}
