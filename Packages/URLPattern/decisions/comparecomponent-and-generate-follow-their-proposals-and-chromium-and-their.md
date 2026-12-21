# compareComponent and generate follow their proposals and Chromium, and their tentative files run

Decided by the owner (#1739): implement the proposed `URLPattern.compareComponent()` and `generate()`, and count the `tentative` tests separately on the site, which shows the standard's percentage and the percentage with tentative tests.
Neither is in the URL Pattern Standard, so their behavior comes from the proposals, whatwg/urlpattern issues [61](https://github.com/whatwg/urlpattern/issues/61) and [73](https://github.com/whatwg/urlpattern/issues/73), and from Chromium's implementation (`url_pattern::Component::Compare` and `ComparePart` in Blink, `Pattern::Generate` in liburlpattern), which web-platform-tests' tentative files check.
`compareComponent()` compares part lists part by part: by kind, then modifier, then prefix, value, and suffix by UTF-8 bytes, with a missing part counted as empty fixed text.
`generate()` fills only named segment wildcards with no modifier, encodes each value with the component's encoding callback, and rejects a value whose encoding holds the component's delimiter, as Chromium does until the proposal settles it.
A component keeps its part list, options, and which encoding callback compiled it (`URLPatternEncoding`), rather than a closure, so that `URLPattern` stays `Hashable`.
`URLPatternServedPageTests` runs `urlpattern-compare.tentative.any.js`, its `.https` twin, and `urlpattern-generate.tentative.any.js` whole, through the page's `URLPattern` class (#1977).
Rejected: leaving the files not run because the API is not standard, which kept the row from ever being complete.
