import CSSParser
import DOM
import Infra

/// The stylesheets a document brings itself: its `style` elements, in tree
/// order.
///
/// HTML, section 4.2.6, "The style element": the element's child text
/// content is a CSS style sheet when its `type` attribute is absent, empty,
/// or `text/css` (ASCII case-insensitive); its `media` attribute limits
/// where it applies. SVG's `style` element works the same way.
///
/// `<link rel=stylesheet>` and `@import` need fetching: `load(in:document:loader:)` does, and
/// `authorStylesheets(in:document:loaded:)` puts what it loaded where the document has it now.
/// Without it they are left out.
///
/// A `style` element that `policy` does not allow is left out, as its CSP would have it.
public enum DocumentStylesheets {
  /// The document's stylesheets in tree order. A `style` element or linked stylesheet in
  /// `loaded` is taken from there; a linked one that is not is left out, and a `style`
  /// element that is not is read without its `@import`s.
  public static func authorStylesheets(
    in tree: DOMTree, document: NodeID, loaded: LoadedStylesheets = LoadedStylesheets(),
    policy: (any InlineStylePolicy)? = nil
  ) -> [Stylesheet] {
    pendingStylesheets(in: tree, document: document, policy: policy).compactMap { pending in
      guard var sheet = loaded[pending.source] ?? pending.source.withoutLoading else { return nil }
      if let media = pending.media { sheet.limit(to: MediaQueryParser.parseList(media)) }
      if let parent = pending.ownerParent { sheet.rootImplicitScopes(at: parent) }
      return sheet
    }
  }

  /// The `style` elements and `link` elements with `rel=stylesheet`, in
  /// tree order, with every `@import` loaded through `loader`. A linked
  /// stylesheet that fails to load is left out.
  public static func authorStylesheets(
    in tree: DOMTree, document: NodeID, loader: any StylesheetLoading,
    policy: (any InlineStylePolicy)? = nil
  ) async -> [Stylesheet] {
    let loaded = await load(in: tree, document: document, loader: loader, policy: policy)
    return authorStylesheets(in: tree, document: document, loaded: loaded, policy: policy)
  }

  /// Loads the document's stylesheets with their `@import`s, each once however often the
  /// document has it. Every one is loaded at once, so a document waits for its slowest
  /// stylesheet, not for the sum of them.
  public static func load(
    in tree: DOMTree, document: NodeID, loader: any StylesheetLoading,
    policy: (any InlineStylePolicy)? = nil
  ) async -> LoadedStylesheets {
    let sources = sources(in: tree, document: document, policy: policy)
    return await withTaskGroup(of: (PendingStylesheet.Source, Stylesheet?).self) { group in
      for source in sources {
        group.addTask { (source, await source.load(with: loader)) }
      }
      var loaded = LoadedStylesheets()
      for await (source, sheet) in group {
        loaded[source] = sheet
      }
      return loaded
    }
  }

  /// How many stylesheets `authorStylesheets(in:document:loader:policy:)` asks its loader for
  /// before it has read any it fetched: one per linked stylesheet and one per `@import` in a
  /// `style` element, once for those the document has twice, each requested with no base URL.
  /// The `@import`s of fetched stylesheets come later, with the importing stylesheet's URL as
  /// their base. A caller can count these before any fetch starts.
  public static func fetchCountBeforeReading(
    in tree: DOMTree, document: NodeID, policy: (any InlineStylePolicy)? = nil
  ) -> Int {
    sources(in: tree, document: document, policy: policy).reduce(0) { count, source in
      switch source {
      case .link: count + 1
      case .text(let text): count + Stylesheet(parsing: text, origin: .author).imports.count
      }
    }
  }

  /// What the document's stylesheets are loaded from, each once.
  private static func sources(
    in tree: DOMTree, document: NodeID, policy: (any InlineStylePolicy)?
  ) -> Set<PendingStylesheet.Source> {
    Set(pendingStylesheets(in: tree, document: document, policy: policy).map(\.source))
  }

  /// The document's `style` and linked stylesheets, in tree order, not
  /// loaded yet.
  private static func pendingStylesheets(
    in tree: DOMTree, document: NodeID, policy: (any InlineStylePolicy)?
  ) -> [PendingStylesheet] {
    tree.descendants(of: document).compactMap { node in
      guard tree.kind(of: node) == .element else { return nil }
      let media = tree.attribute(localName: "media", namespace: nil, of: node)
      let parent = tree.parent(of: node)
      if let text = styleElementText(node, in: tree, policy: policy) {
        return PendingStylesheet(source: .text(text), media: media, ownerParent: parent)
      }
      guard let href = LinkedStylesheet.href(of: node, in: tree) else { return nil }
      return PendingStylesheet(source: .link(href), media: media, ownerParent: parent)
    }
  }

  /// The text of a `style` element that holds CSS, or nil for any other
  /// element.
  private static func styleElementText(
    _ node: NodeID, in tree: DOMTree, policy: (any InlineStylePolicy)?
  ) -> String? {
    guard tree.localName(of: node) == "style" else { return nil }
    let namespace = tree.namespaceURI(of: node)
    guard namespace == .htmlNamespace || namespace == .svgNamespace else { return nil }
    if let type = tree.attribute(localName: "type", namespace: nil, of: node),
      !type.isEmpty, type.lowercased() != "text/css"
    {
      return nil
    }
    let text = childText(of: node, in: tree)
    if let policy, !policy.allowsStyleElement(node, text: text, in: tree) { return nil }
    return text
  }

  /// "Child text content": the data of the element's text children.
  private static func childText(of element: NodeID, in tree: DOMTree) -> String {
    tree.children(of: element)
      .filter { tree.kind(of: $0) == .text || tree.kind(of: $0) == .cdataSection }
      .compactMap { tree.data(of: $0) }
      .joined()
  }
}

extension Stylesheet {
  /// Makes every rule apply only where `media` matches, as a `media`
  /// attribute does for a whole stylesheet.
  mutating func limit(to media: MediaQueryList) {
    for index in items.indices {
      switch items[index] {
      case .layer(let name, let conditions):
        items[index] = .layer(name, conditions: [media] + conditions)
      case .styleRule(var rule):
        rule.conditions.insert(media, at: 0)
        items[index] = .styleRule(rule)
      case .keyframes(var rule):
        rule.conditions.insert(media, at: 0)
        items[index] = .keyframes(rule)
      }
    }
  }

  /// Roots every implicit `@scope` at `parent`, the parent of the
  /// stylesheet's owner node (CSS Cascading and Inheritance 6, section
  /// 2.5.1).
  mutating func rootImplicitScopes(at parent: NodeID) {
    for index in items.indices {
      guard case .styleRule(var rule) = items[index],
        rule.scopes.first.map({ $0.start == nil }) == true
      else { continue }
      rule.scopes[0].implicitRoot = parent
      items[index] = .styleRule(rule)
    }
  }
}

extension MediaQueryParser {
  /// Parses the text of a `media` attribute.
  static func parseList(_ text: String) -> MediaQueryList {
    var parser = CSSSyntaxParser(text)
    return parseList(parser.parseComponentValueList())
  }
}
