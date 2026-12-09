import DisplayList
import StyleOutput

extension LayerPainter {
  /// The shadows of a text fragment's glyph runs, the last shadow first.
  ///
  /// CSS Text Decoration 3, section 4: text shadows are painted under the
  /// text, "the first specified shadow is on top".
  func textShadows(of runs: [GlyphRun], style: ComputedStyle) -> [Command] {
    style.textShadow.reversed().flatMap { shadow -> [Command] in
      let textShadow = TextShadow(
        offset: Point(x: shadow.offsetX, y: shadow.offsetY), blur: shadow.blur,
        color: Color(shadow.color.resolved(currentColor: style.color)))
      return runs.map { .drawTextShadow(glyphRun: $0, shadow: textShadow) }
    }
  }
}
