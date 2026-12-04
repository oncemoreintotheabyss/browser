import StyleOutput

/// One box of the box tree: what an element, a run of text, or the rules for
/// anonymous boxes generated, before anything is measured or placed.
///
/// [CSS Display 4, section 1.1](https://drafts.csswg.org/css-display-4/#intro)
struct Box: Hashable, Sendable {
  /// What a box is, as far as layout tells boxes apart.
  enum Kind: Hashable, Sendable {
    /// An inline-level block container (`display: inline-block`).
    case atomicInline

    /// A block-level block container. After the box tree is built its
    /// children are either all block-level or all inline-level.
    case block

    /// An inline box. Its children are inline-level.
    case inline

    /// A run of text, with the text as the document has it.
    case text(String)
  }

  var kind: Kind

  /// The styled node that generated the box, or nil for an anonymous box.
  var node: StyledNodeID?

  /// The computed style. An anonymous box inherits from the box it is in.
  var style: ComputedStyle

  var children: [Box] = []

  /// Whether this is the root element's box.
  var isRoot = false

  /// False on every piece but the first of an inline box that was split
  /// around a block: only the first piece has the box's left margin, border,
  /// and padding.
  var hasStartEdge = true

  /// False on every piece but the last of an inline box that was split
  /// around a block: only the last piece has the box's right margin, border,
  /// and padding.
  var hasEndEdge = true

  var isBlockLevel: Bool { kind == .block }

  var isAnonymous: Bool { node == nil }

  /// Whether the box is text that white space collapsing would remove
  /// entirely were it alone on a line: nothing but collapsible white space.
  ///
  /// [CSS Text 3, section 4.1.1](https://drafts.csswg.org/css-text-3/#white-space-phase-1)
  var isCollapsibleWhiteSpace: Bool {
    guard case .text(let text) = kind else { return false }
    switch style.whiteSpaceCollapse {
    case .breakSpaces, .preserve, .preserveSpaces:
      return text.isEmpty
    case .collapse:
      return text.unicodeScalars.allSatisfy { Self.spaces.contains($0) || Self.breaks.contains($0) }
    case .preserveBreaks:
      return text.unicodeScalars.allSatisfy { Self.spaces.contains($0) }
    }
  }

  /// The characters CSS Text calls spaces and tabs.
  private static let spaces: Set<Unicode.Scalar> = [" ", "\t"]

  /// The characters CSS Text calls segment breaks, once HTML has normalized
  /// line endings, plus the two other characters HTML counts as white space.
  private static let breaks: Set<Unicode.Scalar> = ["\n", "\r", "\u{0C}"]

  /// Whether the box starts a new block formatting context for its contents.
  ///
  /// [CSS 2, section 9.4.1](https://drafts.csswg.org/css2/#block-formatting)
  /// and [CSS Display 4, section 2.2 (`flow-root`)](https://drafts.csswg.org/css-display-4/#valdef-display-flow-root).
  /// The root element's box is counted too, since its margins never collapse
  /// ([CSS 2, section 8.3.1](https://drafts.csswg.org/css2/#collapsing-margins)).
  var establishesBlockFormattingContext: Bool {
    if isRoot || kind == .atomicInline { return true }
    if style.overflowX != .visible || style.overflowY != .visible { return true }
    if case .box(_, let inside, _) = style.display, inside != .flow { return true }
    return false
  }
}
