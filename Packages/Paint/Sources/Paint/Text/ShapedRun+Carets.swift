import Typesetting

extension ShapedRun {
  /// The run with each cluster where Layout put it in its text fragment,
  /// which is where the caret before the cluster goes: in right-to-left text
  /// that is its right edge. Shaping alone does not know of `letter-spacing`
  /// and `word-spacing`.
  ///
  /// - Parameters:
  ///   - carets: For each UTF-16 offset into the fragment's text, how far
  ///     right of the fragment's left edge the caret goes.
  ///   - start: How far right of that edge the run starts.
  func placed(at carets: [Double], start: Double) -> ShapedRun {
    var placed = self
    for (cluster, indices) in Dictionary(grouping: glyphs.indices, by: { glyphs[$0].cluster }) {
      guard carets.indices.contains(cluster),
        let left = indices.map({ glyphs[$0].position.x }).min()
      else { continue }
      let width = indices.reduce(0) { $0 + glyphs[$1].advance }
      let newLeft = direction == .rightToLeft ? carets[cluster] - width : carets[cluster]
      for index in indices {
        placed.glyphs[index].position.x += newLeft - start - left
      }
    }
    return placed
  }
}
