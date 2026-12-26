import DOM
import StyleOutput

extension StyledTreeBuilder {
  /// An element's or pseudo-element's counters while it is being built.
  struct ElementCounters {
    var set: CounterScopes.CounterSet
    /// Its identity as the creator of counters.
    var creator: Int
    /// Its parent's styled node, to tell its siblings' counters.
    var parent: Int?

    /// The innermost counter of `name`, instantiated at 0 when there is
    /// none, as `counter()` and `counters()` do (CSS Lists 3, section 4.7).
    mutating func counter(_ name: String) -> CounterScopes.Counter {
      if let counter = set.innermost(name) { return counter }
      set.instantiate(name, value: 0, isReversed: false, creator: creator, creatorParent: parent)
      return set[set.count - 1]
    }

    /// Makes sure the innermost counter of `name` is one this element may
    /// change. Inside a style-contained subtree, a counter from outside it
    /// is not: "create a new counter" instead (CSS Containment 2, section
    /// 3.4), nested within it.
    mutating func makeChangeable(_ name: String, boundary: Int?) {
      guard let boundary else {
        _ = counter(name)
        return
      }
      if let counter = set.innermost(name), counter.creator > boundary { return }
      set.instantiate(name, value: 0, isReversed: false, creator: creator, creatorParent: parent)
    }
  }

  /// The text of a `content` list. Quotes nest across the document in tree
  /// order (CSS Generated Content 3, section 4.2): `open-quote` uses the
  /// quote for the current depth and goes one deeper, `close-quote` goes
  /// one shallower and uses that depth's, and "a close-quote or
  /// no-close-quote that would make the quote depth negative ... is
  /// ignored".
  /// `quotes` is not supported, so the quotes are `auto`'s for English:
  /// double curly quotes outside, single ones inside.
  mutating func generatedText(
    _ items: [GeneratedContent.Item], of element: NodeID, counters: inout ElementCounters
  ) -> String {
    var text = ""
    for item in items {
      switch item {
      case .string(let string):
        text += string
      case .attribute(let name):
        text += matcher.tree.tree.attribute(localName: name, namespace: nil, of: element) ?? ""
      case .counter(let name, let style):
        text += CounterStyle.representation(counters.counter(name).value, style: style)
      case .counters(let name, let separator, let style):
        _ = counters.counter(name)
        text += counters.set.filter { $0.name == name }
          .map { CounterStyle.representation($0.value, style: style) }
          .joined(separator: separator)
      case .openQuote:
        text += quoteDepth == 0 ? "\u{201C}" : "\u{2018}"
        quoteDepth += 1
      case .noOpenQuote:
        quoteDepth += 1
      case .closeQuote:
        guard quoteDepth > 0 else { continue }
        quoteDepth -= 1
        text += quoteDepth == 0 ? "\u{201D}" : "\u{2019}"
      case .noCloseQuote:
        quoteDepth = max(quoteDepth - 1, 0)
      }
    }
    return text
  }

  /// Adds a list item's `::marker` as its first child (CSS Lists 3,
  /// section 3.1), with the marker's contents as its text (section 3.2):
  /// the marker's own `content` when it is not `normal`, else the marker
  /// string of the item's `list-style-type`, made from the `list-item`
  /// counter (section 3.4). No marker when that is empty.
  mutating func appendMarker(
    of element: NodeID,
    to styledNode: StyledNodeID,
    style: ComputedElement,
    container: Display?
  ) {
    guard case .box(_, _, isListItem: true) = style.style.display,
      let computed = computePseudoElement(.marker, of: element, style: style, container: container)
    else { return }
    var counters = elementCounters(computed, of: element, parent: styledNode)
    let text: String
    switch (computed.content, computed.style.listStyleType) {
    case (.none, _), (.normal, .none):
      return
    case (.items(let items, _), _):
      text = generatedText(items, of: element, counters: &counters)
    case (.normal, .string(let string)):
      text = string
    case (.normal, .counterStyle(let name)):
      text = CounterStyle.markerString(counters.counter("list-item").value, style: name)
    }
    appendGeneratedNode(.marker, of: element, style: computed, text: text, to: styledNode)
    counterScopes.record(
      counters.set, node: counters.creator, parent: styledNode.index, hasChildren: false)
  }
}
