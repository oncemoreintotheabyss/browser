# Alignment values are a keyword with an overflow position and flex-start computes to flow-start

`ItemAlignment` and `ContentDistribution` are structs: a keyword enum, an optional `OverflowAlignment` (`safe`, `unsafe`), and for `ItemAlignment` an `isLegacy` flag.
Rejected: one enum case per combination (`safeCenter`, `unsafeFlowEnd`, `legacyLeft`), which multiplies every position by three and makes every consumer list each variant.
Rejected: dropping `safe` and `unsafe` in Style, as before; `getComputedStyle()` must give them back, and a layout that applies `safe` later needs them.
`flex-start` and `flex-end` are not keywords of the computed value: the current CSS Box Alignment 3 draft makes them legacy aliases of `flow-start` and `flow-end`, and web-platform-tests expect them computed as such.
In flex layout `flow-start` is the old `flex-start`; in grid it is `start`.
The JSON and `cssText` form is the value as `getComputedStyle()` writes it (`"safe flow-end"`, `"legacy left"`), so fixtures read like CSS.
`legacy` alone never reaches the contract: Style computes it to the parent's legacy value, or `normal`.
