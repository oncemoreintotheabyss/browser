# `font-feature-settings` goes on the span and onto a copy of the font

`TextSpan.fontFeatures` is a list of `FontFeature`s (OpenType tag and value).
`TextShaper.shape(_:font:direction:features:)` makes a copy of the cached `CTFont` with `kCTFontFeatureSettingsAttribute` in the simplified tag-and-value form the header documents (`CTFontDescriptor.h`: "An OpenType setting can be either an array pair of tag string and value number"), where "the last setting in the list will take precedence".
A span with letter spacing gets `liga`, `clig`, `dlig`, and `hlig` off first, then its own settings, so `font-feature-settings` wins as CSS Text 3 §7.2 says.
Fallback fonts take their defaults.
Rejected: features on `FontRequest` (they do not change which face is chosen, and every request is a cache key for resolution); caching feature copies of fonts (the copy is cheap next to shaping, and only spans with settings pay it).
The fake has no features, so settings change nothing there; that is the one item it does not model, because nothing about its glyphs could change.
