# Bold and oblique are synthesized when the family lacks them

`FontResolver` marks each face it chooses with `DisplayList.Font.syntheticBold` when a weight of 600 or more was asked for and the face is lighter than 600, and with `syntheticOblique` when italic or oblique was asked for and the face is upright; the rasterizer thickens or slants the glyphs.
Advances are not changed, so measuring and drawing agree.
The marks are on the requested fonts, so runs shaped in them keep them; a system fallback font CoreText picks for a missing character gets none.
The system UI font is never marked: its weight is a variation and its italic a trait, so it has every weight and slant.
Rejected: CoreText's own synthetic traits (`CTFontCreateCopyWithSymbolicTraits` fails for a face without the trait, and a font would then mean different glyph outlines to different consumers).
`font-synthesis` is not in the computed style, so synthesis is always allowed, its initial value.
