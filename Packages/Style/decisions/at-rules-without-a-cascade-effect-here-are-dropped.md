# At-rules without a cascade effect here are dropped

`@font-face`, `@keyframes`, `@page`, `@property`, `@counter-style`, `@container`, `@scope`, `@starting-style`, and unknown at-rules are dropped with their contents.
`@container` and `@scope` hold style rules, but applying them needs layout and scoping roots; dropping them is what a browser that does not support them does.
`@import` and `<link rel=stylesheet>` are loaded through `StylesheetLoading` (see the loading decision).
