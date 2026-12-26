import DOM

extension Page {
  /// Leaves `article` with the markup that says something: its pictures and players, its data
  /// in tables, and paragraphs, without what only served the page around it.
  mutating func cleanUp(_ article: NodeID) {
    restoreImages(in: article)
    restorePlayers(in: article)
    makeAddressesAbsolute(in: article)
    removeEmbedsThatAreNoPlayers(in: article)
    removeIcons(in: article)
    unwrapLayoutTables(in: article)
    removeLooks(in: article)
    removeEmptyElements(in: article)
    unwrapWrappers(in: article)
    makeParagraphs(in: article)
    unwrapWrappers(in: article)
  }
}
