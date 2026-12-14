# Fonts are resolved once per render, by exact PostScript name or from data

`FontSource.installed` goes through `CTFontCreateWithName`, and the result is used only if its PostScript name is the one asked for: CoreText answers an unknown name with a fallback font, in which every glyph identifier would be wrong, so the run is skipped instead.
`FontSource.loaded` goes through `CTFontManagerCreateFontDescriptorFromData`, which does not register the font with the system.
Variation axes are applied with `kCTFontVariationAttribute`.
Resolved fonts are remembered for one render.
Limits: font data is parsed again on every render (a cache that outlives a render belongs with whoever owns the resources); a collection file gives its first face; the variation path has no test because no font that ships everywhere is known to expose stable axes.
