# Namespace prefixes are resolved while parsing

A `SelectorNamespace` holds the namespace URI, and the prefix only for serialization, so a parsed selector can be matched without the stylesheet's `@namespace` rules.
`*|name` without a default namespace is stored as the unprefixed form, which means the same and serializes as wpt expects (`*|*` as `*`).
A compound selector without a type selector records the default namespace it is limited to in `implicitNamespace`; the subject of a selector inside `:is()`, `:where()`, and `:not()` is exempt, as section 4.2 says.
