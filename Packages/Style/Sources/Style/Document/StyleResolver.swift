import DOM
import Selectors
import StyleOutput
import Typesetting

/// Styles documents: the rules of a set of stylesheets, matched and
/// cascaded for each element of a `DOMTree`, and computed into a
/// `StyledTree`.
///
/// Create one per set of stylesheets and viewport; style any number of
/// documents with it.
public struct StyleResolver: Sendable {
  public let ruleSet: RuleSet
  public let environment: MediaEnvironment
  /// The fonts' metrics for `ex`, `ch`, `cap`, `ic`, and `lh`; nil uses
  /// the fallbacks of `FontMetrics.fallback`.
  let fontMetrics: FontMetricsTable?

  /// - Parameter textMeasurer: What measures fonts for the font-relative
  ///   units: `TextMeasurer` for the system's fonts, `FixedWidthTextMeasurer`
  ///   in tests, or nil for CSS Values 4's fallback ratios.
  public init(
    stylesheets: [Stylesheet],
    environment: MediaEnvironment,
    textMeasurer: (any TextMeasuring)? = nil
  ) {
    ruleSet = RuleSet(stylesheets: stylesheets, environment: environment)
    self.environment = environment
    fontMetrics = textMeasurer.map(FontMetricsTable.init)
  }

  /// The styled tree of a document.
  ///
  /// - Parameters:
  ///   - states: What the embedder knows of each element's state (hover,
  ///     focus, form controls) for the pseudo-classes that depend on it.
  ///   - policy: Which `style` attributes may apply; nil for all of them.
  public func style(
    _ tree: DOMTree,
    document: NodeID,
    states: [NodeID: Set<ElementState>] = [:],
    policy: (any InlineStylePolicy)? = nil
  ) -> StyledDocument {
    var builder = StyledTreeBuilder(
      resolver: self,
      matcher: SelectorMatcher(tree: DOMSelectorTree(tree: tree, states: states)),
      policy: policy
    )
    var styled = builder.build(document: document)
    styled.markCanvases(in: tree, scripting: environment.scripting)
    styled.markTableSpans(in: tree)
    styled.markFormControls(in: tree) { fontMetrics?.metrics(of: $0) ?? .fallback }
    return styled
  }

  /// Styles an HTML or XML document with the user-agent stylesheet for
  /// HTML, the given stylesheets (user stylesheets, and linked or imported
  /// ones a loader fetched), and the document's own `style` elements, in
  /// that order.
  public static func styleDocument(
    _ tree: DOMTree,
    document: NodeID,
    environment: MediaEnvironment,
    stylesheets: [Stylesheet] = [],
    textMeasurer: (any TextMeasuring)? = nil
  ) -> StyledDocument {
    let sheets =
      [Stylesheet.userAgentHTML] + stylesheets
      + DocumentStylesheets.authorStylesheets(in: tree, document: document)
    return StyleResolver(stylesheets: sheets, environment: environment, textMeasurer: textMeasurer)
      .style(tree, document: document)
  }

  /// Styles a document as `styleDocument(_:document:environment:stylesheets:textMeasurer:)`
  /// does, with its `link` elements' stylesheets and every `@import` in
  /// its stylesheets fetched through `loader`, in document order.
  public static func styleDocument(
    _ tree: DOMTree,
    document: NodeID,
    environment: MediaEnvironment,
    stylesheets: [Stylesheet] = [],
    textMeasurer: (any TextMeasuring)? = nil,
    loader: any StylesheetLoading
  ) async -> StyledDocument {
    let author = await DocumentStylesheets.authorStylesheets(
      in: tree, document: document, loader: loader)
    let sheets = [Stylesheet.userAgentHTML] + stylesheets + author
    return StyleResolver(stylesheets: sheets, environment: environment, textMeasurer: textMeasurer)
      .style(tree, document: document)
  }

  /// The cascaded and computed values of one element or pseudo-element.
  func compute(
    _ matched: [MatchedDeclaration],
    computer: StyleComputer
  ) -> ComputedElement {
    let hasLogical = matched.contains {
      if case .logical = $0.declaration.property { true } else { false }
    }
    var writingMode = computer.parent.style.writingMode
    var direction = computer.parent.style.direction
    let keywords = SubstitutedKeywords(matched, computer: computer)
    if hasLogical {
      // CSS Logical Properties 1, section 4: flow-relative properties map
      // onto physical ones by the element's own computed writing mode and
      // direction, so those two are cascaded first.
      let first = Cascade.cascadedValues(matched, keywords: keywords) { id in
        switch id {
        case .custom, .physical(.direction), .physical(.writingMode): id
        default: nil
        }
      }
      let computed = computer.compute(first).style
      writingMode = computed.writingMode
      direction = computed.direction
    }
    let cascaded = Cascade.cascadedValues(matched, keywords: keywords) { id in
      guard case .logical(let logical) = id else { return id }
      return .physical(logical.physical(writingMode: writingMode, direction: direction))
    }
    return computer.compute(cascaded)
  }
}
