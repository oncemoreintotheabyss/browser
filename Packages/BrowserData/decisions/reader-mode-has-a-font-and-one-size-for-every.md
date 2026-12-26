# Reader mode has a font and one size for every article

Decided by the owner (#3040): `ReaderSettings` holds the font, serif unless changed, and how large articles are drawn.
The size is apart from the zoom of each site in `ZoomStore`, as every article looks the same whichever site it is from.

Column width and colors are not settings.
They can be added later without changing what is stored, since a missing setting reads as its default.

The font is an enum of its own here, not ReaderMode's `ReaderFont`: what is stored must not change when that package does, and BrowserData depends on no package.
