extension StyledTree {
  /// The tree with `zoom` applied: every length of an element's style, and
  /// the natural size of replaced content, multiplied by the element's
  /// effective zoom, the product of its own `zoom` and its ancestors'. Each
  /// style's `zoom` is then that effective zoom, the property's used value,
  /// for what Layout and Paint size by an image's natural size.
  ///
  /// [CSS Viewport 1, section 4](https://drafts.csswg.org/css-viewport-1/#zoom-property):
  /// "To apply zoom, the used value of a CSS property […] is pre-multiplied
  /// (before any other steps in the used value stage) by the used value of
  /// zoom for the element."
  ///
  /// Style builds trees without it, since computed values are not scaled:
  /// Layout and Paint each apply it to the tree they are given. Applying it
  /// again changes nothing.
  public func zoomed() -> StyledTree {
    guard !hasAppliedZoom, nodes.contains(where: \.isZoomed) else { return self }
    var tree = self
    tree.hasAppliedZoom = true
    var zooms: [Double] = []
    zooms.reserveCapacity(nodes.count)
    for index in nodes.indices {
      let inherited = nodes[index].parent.map { zooms[$0.index] } ?? 1
      guard case .element(var style) = nodes[index].content else {
        zooms.append(inherited)
        continue
      }
      let zoom = inherited * style.zoom
      zooms.append(zoom)
      guard zoom != 1 else {
        if style.zoom != 1 {
          style.zoom = 1
          tree.nodes[index].content = .element(style)
        }
        continue
      }
      style.scaleLengths(by: zoom)
      style.zoom = zoom
      tree.nodes[index].content = .element(style)
      tree.nodes[index].replacedContent = nodes[index].replacedContent?.scaled(by: zoom)
    }
    return tree
  }
}

extension StyledNode {
  /// Whether the node is an element with a `zoom` of its own.
  fileprivate var isZoomed: Bool {
    guard case .element(let style) = content else { return false }
    return style.zoom != 1
  }
}

extension ReplacedContent {
  /// The content with its natural size multiplied by `factor`, and as many
  /// pixels as before.
  public func scaled(by factor: Double) -> Self {
    var content = self
    content.pixelWidth = pixelWidth ?? naturalWidth
    content.pixelHeight = pixelHeight ?? naturalHeight
    content.naturalWidth = naturalWidth.map { $0 * factor }
    content.naturalHeight = naturalHeight.map { $0 * factor }
    return content
  }
}
