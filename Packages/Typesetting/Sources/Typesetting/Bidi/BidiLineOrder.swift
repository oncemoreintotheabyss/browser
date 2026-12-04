/// Rules L1 and L2 of the Unicode Bidirectional Algorithm: the part that
/// can only happen once a paragraph has been broken into lines.
enum BidiLineOrder {
  /// Rule L1: the levels of one line. Trailing whitespace, and whitespace
  /// before a segment or paragraph separator, drops to the paragraph level
  /// so that it stays at the end of the line; so do the separators.
  ///
  /// - Parameters:
  ///   - range: The line's characters.
  ///   - paragraph: The paragraph the line is part of.
  static func levels(ofLine range: Range<Int>, in paragraph: BidiParagraph) -> [UInt8] {
    var levels = Array(paragraph.levels[range])
    var isTrailing = true
    for index in range.reversed() {
      let bidiClass = paragraph.classes[index]
      if bidiClass == .segmentSeparator || bidiClass == .paragraphSeparator {
        isTrailing = true
        levels[index - range.lowerBound] = paragraph.baseLevel
      } else if isTrailing, bidiClass.isResetAtLineEnd {
        levels[index - range.lowerBound] = paragraph.baseLevel
      } else {
        isTrailing = false
      }
    }
    return levels
  }

  /// Rule L2: the order to draw a line's characters in, left to right,
  /// given their levels. From the highest level down to the lowest odd
  /// level, every stretch of characters at that level or above is reversed.
  ///
  /// - Returns: For each place on the line, left to right, the index into
  ///   `levels` of the character drawn there.
  static func visualOrder(levels: [UInt8]) -> [Int] {
    var order = Array(levels.indices)
    guard let highest = levels.max(), let lowestOdd = levels.filter({ !$0.isMultiple(of: 2) }).min()
    else {
      return order
    }

    for level in stride(from: highest, through: lowestOdd, by: -1) {
      var index = 0
      while index < order.count {
        guard levels[order[index]] >= level else {
          index += 1
          continue
        }
        var end = index
        while end < order.count, levels[order[end]] >= level {
          end += 1
        }
        order[index..<end].reverse()
        index = end
      }
    }
    return order
  }
}
