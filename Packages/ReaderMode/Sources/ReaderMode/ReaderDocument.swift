import ArticleExtraction
import DOM
import DocumentParser

/// The HTML document that holds an article. It is put together as a tree, so that text from
/// the page can never become markup.
struct ReaderDocument {
  var tree = DocumentTree()
  let article: NodeID
  private let document: NodeID

  init(font: ReaderFont) {
    let html = """
      <!DOCTYPE html>
      <html>
      <head>
      <meta charset="utf-8">
      <meta http-equiv="Content-Security-Policy" content="\(Self.policy)">
      <meta name="viewport" content="width=device-width, initial-scale=1">
      <title></title>
      <style>\(ReaderStyle.css(font: font))</style>
      </head>
      <body><article></article></body>
      </html>
      """
    document = tree.parseDocument(html)
    let article = tree.dom.elements(withTagName: "article", in: document).first
    self.article = article ?? document
  }

  var html: String { tree.serializeHTML(of: document) }

  mutating func setLanguage(_ language: String?, direction: Article.Direction?) {
    guard let root = tree.dom.elements(withTagName: "html", in: document).first else { return }
    if let language { set("lang", to: language, on: root) }
    if let direction { set("dir", to: direction.rawValue, on: root) }
  }

  /// Adds the title, and under it the author, the site, and the date, those the article has.
  mutating func addHeader(of article: Article, date: String?) {
    if let title = article.title {
      if let element = tree.dom.elements(withTagName: "title", in: document).first {
        append(tree.dom.createTextNode(title, in: document), to: element)
      }
      append(makeElement("h1", text: title), to: self.article)
    }
    let details = [article.byline, article.siteName, date].compactMap(\.self)
    guard !details.isEmpty else { return }
    let line = makeElement("p")
    set("class", to: "details", on: line)
    for (index, detail) in details.enumerated() {
      if index > 0 { append(tree.dom.createTextNode(" · ", in: document), to: line) }
      // Isolated, as each can be in a script of another direction.
      append(makeElement("bdi", text: detail), to: line)
    }
    append(line, to: self.article)
  }

  mutating func addContent(_ html: String) {
    let content = makeElement("div")
    append(content, to: article)
    tree.parseFragment(html, into: content)
    linkPlayers(in: content)
    boxTables(in: content)
  }

  /// Puts every table in a box of its own, which scrolls when the table is wider.
  private mutating func boxTables(in content: NodeID) {
    let tables = elements(named: ["table"], in: content).filter { table in
      !tree.dom.ancestors(of: table).contains { tree.dom.localName(of: $0) == "table" }
    }
    for table in tables {
      let box = makeElement("div")
      set("class", to: "table", on: box)
      replace(table, with: box)
      append(table, to: box)
    }
  }

  /// Nothing loads but pictures, sound, and video, and nothing runs: an article needs no
  /// script, and one of the page's could otherwise come along.
  ///
  /// https://w3c.github.io/webappsec-csp/
  private static let policy =
    "default-src 'none'; img-src * data:; media-src *; style-src 'unsafe-inline'; "
    + "form-action 'none'; base-uri 'none'"
}
