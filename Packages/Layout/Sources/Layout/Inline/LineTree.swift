/// Nests the leaves and inline box pieces of one line: each goes in the
/// piece of the box it is directly in, the one that covers where it is
/// when bidirectional reordering split the box, and pieces of a box go in
/// the pieces of its parent the same way.
struct LineTree {
  let content: InlineContent
  let leaves: [LineLeaf]
  let pieces: [PlacedInline]

  /// For each leaf, the index in `pieces` of the piece it goes in, or nil
  /// for the line itself.
  private let leafParents: [Int?]

  /// For each piece, the index of the piece it goes in, or nil.
  private let pieceParents: [Int?]

  init(content: InlineContent, leaves: [LineLeaf], pieces: [PlacedInline]) {
    self.content = content
    self.leaves = leaves
    self.pieces = pieces
    leafParents = leaves.map { leaf in
      Self.piece(holding: leaf.item.left, in: leaf.box, pieces: pieces, content: content)
    }
    pieceParents = pieces.map { piece in
      Self.piece(
        holding: piece.left,
        in: content.parent(of: piece.boxIndex),
        pieces: pieces,
        content: content
      )
    }
  }

  /// The items directly in the piece at `index`, or directly on the line
  /// for nil, left to right.
  func children(of index: Int?) -> [PlacedItem] {
    var found: [Sorted] = []
    for (leafIndex, leaf) in leaves.enumerated() where leafParents[leafIndex] == index {
      found.append(Sorted(item: leaf.item, offset: leaf.offset, sequence: found.count))
    }
    for (pieceIndex, piece) in pieces.enumerated() where pieceParents[pieceIndex] == index {
      var piece = piece
      piece.children = children(of: pieceIndex)
      let firstSpan = content.paragraph.inlineBoxes[piece.boxIndex].spans.lowerBound
      found.append(
        Sorted(
          item: .inline(piece), offset: content.spanStarts[firstSpan], sequence: found.count))
    }
    return found.sorted().map(\.item)
  }

  /// An item with what it is sorted by: where it starts, then where it is
  /// in the text, then the order it was found in, so that the result never
  /// depends on the sort.
  private struct Sorted: Comparable {
    var item: PlacedItem
    var offset: Int
    var sequence: Int

    static func < (first: Self, second: Self) -> Bool {
      (first.item.left, first.offset, first.sequence)
        < (second.item.left, second.offset, second.sequence)
    }

    static func == (first: Self, second: Self) -> Bool {
      first.sequence == second.sequence
    }
  }

  /// The piece of `box`, or of its nearest ancestor that has one on the
  /// line, that covers `left`; the first of them when none does.
  private static func piece(
    holding left: Double,
    in box: Int?,
    pieces: [PlacedInline],
    content: InlineContent
  ) -> Int? {
    var box = box
    while let current = box {
      let candidates = pieces.indices.filter { pieces[$0].boxIndex == current }
      if let first = candidates.first {
        let covering = candidates.first { index in
          let piece = pieces[index]
          return piece.left - 0.001 <= left && left <= piece.left + piece.width + 0.001
        }
        return covering ?? first
      }
      box = content.parent(of: current)
    }
    return nil
  }
}
