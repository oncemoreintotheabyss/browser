# Shadows are commands that draw only the shadow

`drawBoxShadow` and `drawTextShadow` draw a shadow and nothing else; the box's background and the glyphs are their own commands, painted after.
CSS paints a box's outer shadows under its background, its inner shadows over it and under the border, and text shadows under the text, each list with its first shadow on top, which is an order Paint can give plainly as commands.
An outer shadow is only drawn outside its box, as CSS says, so a box with a transparent background does not show its own shadow through it.
Rejected: a `pushShadow`/`popShadow` scope that shadows whatever is drawn inside it (CoreGraphics' model): CSS shadows are not the shadow of what is drawn (an outer box shadow is the box's shape, whether or not it has a background) and one element can have several, so a scope would need its contents drawn once per shadow.
