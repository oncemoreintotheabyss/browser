# The CSS3 Selectors suite runs from the pinned checkout, scripts and all

The suite's files observe matching through computed colors, so they are the best end-to-end check of matching and cascade together.
Their scripts use a handful of JavaScript forms, so a small reader of exactly those forms runs them as they are (the same trade `Selectors` made for its attribute-case files): the suite tracks upstream and gets a real ratchet.
Rejected: porting each file's expectations by hand into fixtures, which goes stale, and waiting for a JavaScript engine.
Reftests whose reference is a lime/unstyled row of paragraphs are checked from computed backgrounds, a style-level reading of "renders like the reference"; the other reftests wait for rendering.
