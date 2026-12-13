# URLPattern runs on ICU, for now

WebURL now has the URL Pattern Standard's `URLPattern` (issue 1210): the constructor string parser, the pattern tokenizer and parser, the regular expressions and normalized pattern strings it generates, canonicalization through WebURL's own parser with state overrides, and matching. It runs web-platform-tests' `urlpatterntestdata.json` and three ported files, and passes all but one case.

The standard compiles each component to an ECMAScript regular expression with the `v` flag. WebURL runs them on the system ICU, which it already links, after a small translation of the syntax ICU reads differently. The one failing case is a real difference between the two engines: an optional group that matches the empty string captures `""` in ICU and nothing in ECMAScript. The repo's own JSRegExp would match exactly, but every package that uses WebURL would then build a regular expression engine; that choice is left to the owner in issue 1276.
