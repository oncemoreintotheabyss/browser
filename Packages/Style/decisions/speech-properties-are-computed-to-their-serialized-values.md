# Speech properties are computed to their serialized values

CSS Speech 1's longhands are computed per element to the strings `getComputedStyle()` gives, kept by name in `SpeechValues` beside `color-scheme` and `content`.
Nothing speaks a page, so `getComputedStyle()` is the only reader; a typed value for each of sixteen longhands would have no other use.
Giving them a place in `StyleOutput` was rejected for the same reason: no package past Style reads them.
Keywords and `voice-balance` (a number from -100 to 100) are computed as the spec says, and times are written in seconds.
`voice-volume`, `voice-rate`, `voice-pitch`, `voice-range`, `voice-family`, and the cues are kept as written: a pitch or volume resolves against a voice, which nothing chooses yet.
Known limit: a cue's URL is not made absolute.
`voice-family`'s initial value is the implementation's own; here it is the generic voice `neutral`.
