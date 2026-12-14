# Text: gray antialiasing, subpixel positions, no LCD smoothing

Font smoothing is off, so glyph edges are gray, never colored: colored fringes depend on the display and are wrong on a transparent surface, and they would make reference images depend on a system setting.
Subpixel positioning is on and quantization off, so a glyph lands where the display list says, which keeps Layout's advances and the picture in agreement.
