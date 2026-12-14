# ISO-2022-JP encode tests compare without a final escape to ASCII

Upstream's `normalizeStr` in `iso2022jp-encoder.js` drops a trailing ESC ( B from both sides, because some pages' expectations have it and some strip it; the comparison here does the same for ISO-2022-JP.
The error pages replace `normalizeStr`, but a character reference never ends in an escape, so it changes nothing there.
