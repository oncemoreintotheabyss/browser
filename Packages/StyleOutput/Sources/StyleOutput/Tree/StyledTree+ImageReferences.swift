extension StyledTree {
  /// The images the tree's styles name by URL (its background images), each
  /// once, in the order they are first named. Whoever builds the tree loads
  /// them and records each with ``setImage(_:for:)``.
  ///
  /// An element with `display: none`, and everything inside it, is left out:
  /// it makes no box, so nothing of it is drawn.
  public var imageReferences: [ImageReference] {
    var references: [ImageReference] = []
    var seen: Set<ImageReference> = []
    var hidden: Set<StyledNodeID> = []
    for index in nodes.indices {
      let node = StyledNodeID(index: index)
      guard case .element(let style) = nodes[index].content else { continue }
      if style.display == .none || nodes[index].parent.map(hidden.contains) == true {
        hidden.insert(node)
        continue
      }
      for case .url(let reference) in style.backgroundImage where seen.insert(reference).inserted {
        references.append(reference)
      }
    }
    return references
  }
}
