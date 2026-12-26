# A text clip is a push of glyph runs

`pushGlyphClip(glyphRuns:)` clips everything until its `popClip` to the union of the runs' glyph outlines, which is what `background-clip: text` needs: a box's backgrounds drawn through its text.
It reuses `GlyphRun`, so the producer hands over the same runs it draws, and the consumer resolves fonts the same way; the runs' colors are ignored.
It closes with `popClip`, like the other clips, so the bracket rules stay as they are.
Rejected: a mask group (`pushMask`, then the glyphs drawn, then the content), which is more general but needs an offscreen layer per box and a second kind of pop; and a path command with glyph outlines in it, which would put shaping and outline extraction in the producer.
