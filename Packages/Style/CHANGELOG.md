# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The cascade and computed values: a `StyleResolver` matches bucketed rules against a `DOMTree` through `DOMSelectorTree`, cascades by origin, importance, `style` attribute, layers, specificity, and order with every CSS-wide keyword, substitutes `var()`, computes every `StyleOutput` property, and builds a `StyledDocument` with `::before` and `::after`. The HTML user-agent stylesheet, `style` elements, and a readable dump.
- Stylesheets read into flattened style rules: selectors through `Selectors` with CSS Nesting resolved, `@media` kept as conditions and evaluated against a `MediaEnvironment`, `@supports` evaluated, `@layer` blocks and statements, `@namespace`, and `@import` kept for a loader.
- Declarations parse into typed specified values for every `StyleOutput` property, the flow-relative properties, `content`, and custom properties, with shorthands expanded, CSS-wide keywords, `var()` kept for later, and invalid declarations dropped.
- Generated the Style package.
