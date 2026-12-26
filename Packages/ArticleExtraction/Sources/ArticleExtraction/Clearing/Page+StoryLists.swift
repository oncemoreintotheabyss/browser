import DOM

extension Page {
  /// Whether `parts` of `body` are no article, but only announce the site's other pages.
  func isListOfStories(_ parts: [NodeID], in body: NodeID) -> Bool {
    let text = RunningText(of: body, in: tree.dom)
    return StoryLists(of: self, text: text, countsChapters: true).contains(parts)
  }

  /// Takes the lists of other stories out of the article's `parts`, and gives those left.
  /// This has to come after the article is found: with some of its lists gone, the rest of a
  /// front page could pass for one.
  mutating func removeStoryLists(from parts: [NodeID], in body: NodeID) -> [NodeID] {
    let text = RunningText(of: body, in: tree.dom)
    let lists = StoryLists(of: self, text: text, countsChapters: false)
    let kept = parts.filter { !lists.contains($0) }
    for part in kept {
      var next = tree.dom.following(part, within: part)
      while let node = next {
        let isList = lists.contains(node)
        next =
          isList
          ? tree.dom.followingSkippingDescendants(node, within: part)
          : tree.dom.following(node, within: part)
        if isList { removeWithLoneHeading(node) }
      }
    }
    return kept
  }
}
