# Speech and scroll-driven animation properties are computed to their serialized values

CSS Speech 1's longhands are computed per element to the strings `getComputedStyle()` gives, kept by name in `SpeechValues` beside `color-scheme` and `content`.
Scroll-driven Animations 1's longhands are kept the same way, in `TimelineValues`.
Nothing speaks a page, and the animations that would read the timelines run in Style, so `getComputedStyle()` is the only reader; a typed value for each longhand would have no other use.
Giving them a place in `StyleOutput` was rejected for the same reason: no package past Style reads them.
When an animation comes to read a timeline, `TimelineValues` gives way to typed values.
Keywords and `voice-balance` (a number from -100 to 100) are computed as the spec says, and times are written in seconds.
`voice-volume`, `voice-rate`, `voice-pitch`, `voice-range`, `voice-family`, and the cues are kept as written: a pitch or volume resolves against a voice, which nothing chooses yet.
Known limit: a cue's URL is not made absolute.
`voice-family`'s initial value is the implementation's own; here it is the generic voice `neutral`.
The timelines' lengths are made absolute once the element's font is known, after the rest of its style, and a range offset or inset is left out where it is the default.
