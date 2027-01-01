import DOM
import Selectors

/// The user-agent rules the HTML Standard's "Rendering" section adds for a
/// document in quirks mode. They rank below the rest of the user-agent
/// stylesheet, none of which sets the same properties on the same elements.
enum QuirksModeStylesheet {
  /// The quirks mode rules' declarations for an element, the winning ones
  /// last; none for an element of a document in another mode.
  static func declarations(
    of element: NodeID, matcher: SelectorMatcher<DOMSelectorTree>, filter: AncestorFilter
  ) -> [CascadeDeclaration] {
    guard matcher.tree.isInQuirksModeDocument(element) else { return [] }
    return ruleSet.matches(element, pseudoElement: nil, matcher: matcher, filter: filter).entries
      .sorted { ($0.specificity, $0.rule) < ($1.specificity, $1.rule) }
      .flatMap { ruleSet.rules[$0.rule].declarations }
  }

  private static let ruleSet = RuleSet(
    stylesheets: [Stylesheet(parsing: text, origin: .userAgent)],
    environment: MediaEnvironment(width: 0, height: 0))

  private static let text = """
    @namespace "http://www.w3.org/1999/xhtml";

    /* 15.3.3 Flow content */
    form { margin-block-end: 1em; }

    /* 15.3.7 Lists */
    li { list-style-position: inside; }
    li :is(dir, menu, ol, ul) { list-style-position: outside; }
    :is(dir, menu, ol, ul) :is(dir, menu, ol, ul, li) { list-style-position: unset; }

    /* 15.3.8 Tables */
    table {
      font-weight: initial;
      font-style: initial;
      font-variant: initial;
      font-size: initial;
      line-height: initial;
      white-space: initial;
      text-align: initial;
    }

    /* 15.3.10 Form controls */
    input:not([type=image i]), textarea { box-sizing: border-box; }

    /* 15.4.2 Images */
    img[align=left i] { margin-right: 3px; }
    img[align=right i] { margin-left: 3px; }
    """
}
