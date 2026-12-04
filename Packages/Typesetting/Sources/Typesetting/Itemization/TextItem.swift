/// A stretch of a paragraph that can be shaped in one call: text from one
/// span, at one bidirectional embedding level, in one script.
struct TextItem: Hashable {
  /// The item's scalars, as indices into the paragraph's text.
  var range: Range<Int>

  /// The index of the span the text is from, which decides the font.
  var spanIndex: Int

  /// The embedding level, which decides the direction.
  var level: UInt8

  /// The script.
  var script: ScriptCode

  /// The direction the item reads in.
  var direction: TextDirection {
    level.isMultiple(of: 2) ? .leftToRight : .rightToLeft
  }
}

/// Splits text into items: itemization.
struct TextItemizer {
  let text: ParagraphText

  /// The script of each scalar.
  let scripts: [ScriptCode]

  init(text: ParagraphText) {
    self.text = text
    scripts = ScriptResolver.scripts(of: text.scalars)
  }

  /// The items of a range of the text, in text order.
  ///
  /// A character that forces a line break (a line feed, for one) is in no
  /// item: it is never shaped. A tab is an item of its own, because its
  /// width depends on where it lands on the line.
  ///
  /// - Parameters:
  ///   - range: The scalars to itemize.
  ///   - levels: The embedding level of each scalar of `range`.
  func items(in range: Range<Int>, levels: [UInt8]) -> [TextItem] {
    var items: [TextItem] = []
    for index in range where !text.scalars[index].lineBreakClass.isHardBreak {
      let level = levels[index - range.lowerBound]
      let spanIndex = text.spanIndices[index]
      let script = scripts[index]
      if let last = items.last, last.range.upperBound == index, last.level == level,
        last.spanIndex == spanIndex, last.script == script,
        !text.isTab(index), !text.isTab(index - 1)
      {
        items[items.count - 1].range = last.range.lowerBound..<(index + 1)
      } else {
        items.append(
          TextItem(range: index..<(index + 1), spanIndex: spanIndex, level: level, script: script))
      }
    }
    return items
  }
}
