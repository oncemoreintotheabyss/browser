# A page is parsed and styled with scripting enabled (issue 1355), one value (`PagePipeline.scripting`) for the parser's `noscript` and the `scripting` media feature, so `noscript` is hidden and `canvas` replaced, as in SwiftEngine and the browsers WPT is written for, though no script runs here

Choosing it moved no reftest at the pinned commit.
Rejected: disabled for both, which would show fallback content no scripted page expects.
