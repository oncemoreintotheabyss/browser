/// What fetches stylesheets for Style: `<link rel=stylesheet>` and
/// `@import`. Style decides what to fetch and where the result goes in the
/// cascade; the caller resolves URLs, fetches, and decodes.
///
/// Asynchronous, since fetching waits on the network; see Decisions.
public protocol StylesheetLoading: Sendable {
  /// The stylesheet at `url` resolved against `baseURL`, which is the URL
  /// of the stylesheet that imports it, or nil for the document's base URL
  /// (a `link` element, or an `@import` in a `style` element). Nil when it
  /// cannot be fetched, which leaves it out, as a failed fetch does.
  func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet?
}

/// A fetched stylesheet's decoded text, and the URL it was fetched from
/// (after redirects), against which its own `@import` URLs resolve.
public struct FetchedStylesheet: Sendable, Hashable {
  public var url: String
  public var text: String

  public init(url: String, text: String) {
    self.url = url
    self.text = text
  }
}

extension Stylesheet {
  /// The deepest chain of `@import`s followed; deeper ones are left out.
  static let maximumImportDepth = 16

  /// Reads a stylesheet and loads its `@import`s, recursively: each
  /// imported stylesheet's rules take the place of its `@import` rule,
  /// limited to its media and in its layer (CSS Cascading and Inheritance
  /// 5, section 2: the rules are treated "as if they were written in
  /// place of the @import rule"). An import that would loop back to a
  /// stylesheet it is inside, or that fails to load, is left out. A
  /// stylesheet's imports load at once.
  ///
  /// - Parameter url: The stylesheet's own URL, for resolving its imports;
  ///   nil for a `style` element's, which resolve against the document.
  public static func load(
    parsing text: String,
    origin: CascadeOrigin,
    url: String?,
    loader: any StylesheetLoading
  ) async -> Stylesheet {
    await load(
      parsing: text, origin: origin, url: url, loader: loader, chain: url.map { [$0] } ?? [])
  }

  private static func load(
    parsing text: String,
    origin: CascadeOrigin,
    url: String?,
    loader: any StylesheetLoading,
    chain: [String]
  ) async -> Stylesheet {
    var sheet = Stylesheet(parsing: text, origin: origin)
    if let url {
      sheet.relativeImages(to: url)
    }
    guard !sheet.imports.isEmpty, chain.count < maximumImportDepth else { return sheet }
    let rules = sheet.imports
    let children = await withTaskGroup(of: (index: Int, sheet: Stylesheet?).self) { group in
      for (index, rule) in rules.enumerated() {
        group.addTask {
          let child = await loadImport(
            rule, origin: origin, baseURL: url, loader: loader, chain: chain)
          return (index, child)
        }
      }
      var children = [Stylesheet?](repeating: nil, count: rules.count)
      for await result in group {
        children[result.index] = result.sheet
      }
      return children
    }
    let imported = zip(rules, children).compactMap { rule, child in child.map { (rule, $0) } }
    sheet.insert(imported)
    return sheet
  }

  /// The stylesheet an `@import` names, with its own imports loaded; nil when it fails to
  /// load or would loop back to a stylesheet it is inside.
  private static func loadImport(
    _ rule: ImportRule,
    origin: CascadeOrigin,
    baseURL: String?,
    loader: any StylesheetLoading,
    chain: [String]
  ) async -> Stylesheet? {
    guard let fetched = await loader.loadStylesheet(url: rule.url, baseURL: baseURL),
      !chain.contains(fetched.url)
    else { return nil }
    return await load(
      parsing: fetched.text, origin: origin, url: fetched.url, loader: loader,
      chain: chain + [fetched.url])
  }

  /// Puts imported stylesheets' items where their `@import` rules stood.
  mutating func insert(_ imported: [(rule: ImportRule, sheet: Stylesheet)]) {
    var anonymousBase = items.map(\.largestAnonymousLayer).max() ?? 0
    anonymousBase = max(
      anonymousBase, imports.compactMap(\.layer?.largestAnonymousSegment).max() ?? 0)
    var result: [StylesheetItem] = []
    var next = 0
    for (rule, child) in imported {
      while next < min(rule.position, items.count) {
        result.append(items[next])
        next += 1
      }
      let renumbered = child.items.map { $0.offsettingAnonymousLayers(by: anonymousBase) }
      anonymousBase += child.items.map(\.largestAnonymousLayer).max() ?? 0
      result += Self.placed(renumbered, layer: rule.layer, media: rule.media)
    }
    result += items[next...]
    items = result
    imports = []
  }

  /// An imported stylesheet's items in the import's layer and media: the
  /// layer is declared where the `@import` stood (section 6.4.2), and
  /// every rule is nested in it.
  private static func placed(
    _ items: [StylesheetItem], layer: LayerName?, media: MediaQueryList
  ) -> [StylesheetItem] {
    var sheet = Stylesheet(origin: .author, items: items)
    if let layer {
      sheet.items = sheet.items.map { $0.nested(in: layer) }
      sheet.items.insert(.layer(layer, conditions: []), at: 0)
    }
    if !media.queries.isEmpty { sheet.limit(to: media) }
    return sheet.items
  }
}

extension StylesheetItem {
  /// The item with its layer, if any, nested inside `parent`; an unlayered
  /// rule goes in `parent` itself.
  func nested(in parent: LayerName) -> Self {
    switch self {
    case .layer(let name, let conditions):
      return .layer(LayerName(parent.segments + name.segments), conditions: conditions)
    case .styleRule(var rule):
      rule.layer = LayerName(parent.segments + (rule.layer?.segments ?? []))
      return .styleRule(rule)
    case .keyframes(var rule):
      rule.layer = LayerName(parent.segments + (rule.layer?.segments ?? []))
      return .keyframes(rule)
    }
  }

  /// The largest anonymous layer number in the item, or 0.
  var largestAnonymousLayer: Int {
    switch self {
    case .layer(let name, _): name.largestAnonymousSegment
    case .styleRule(let rule): rule.layer?.largestAnonymousSegment ?? 0
    case .keyframes(let rule): rule.layer?.largestAnonymousSegment ?? 0
    }
  }

  /// The item with every anonymous layer number moved up by `offset`, so
  /// an imported stylesheet's anonymous layers stay distinct from the
  /// importer's.
  func offsettingAnonymousLayers(by offset: Int) -> Self {
    switch self {
    case .layer(let name, let conditions):
      return .layer(name.offsettingAnonymous(by: offset), conditions: conditions)
    case .styleRule(var rule):
      rule.layer = rule.layer?.offsettingAnonymous(by: offset)
      return .styleRule(rule)
    case .keyframes(var rule):
      rule.layer = rule.layer?.offsettingAnonymous(by: offset)
      return .keyframes(rule)
    }
  }
}

extension LayerName {
  var largestAnonymousSegment: Int {
    segments.map { segment in
      if case .anonymous(let number) = segment { number } else { 0 }
    }.max() ?? 0
  }

  func offsettingAnonymous(by offset: Int) -> Self {
    LayerName(
      segments.map { segment in
        if case .anonymous(let number) = segment { .anonymous(number + offset) } else { segment }
      })
  }
}
