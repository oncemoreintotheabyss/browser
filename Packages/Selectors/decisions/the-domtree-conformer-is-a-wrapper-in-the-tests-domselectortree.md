# The `DOMTree` conformer is a wrapper in the tests, `DOMSelectorTree`

The library must not depend on `DOM`, and `DOM` must not know selectors, so the conformance belongs to whoever owns both: see "What the Style package should know".
A wrapper, not an extension of `DOMTree`, because the host state needs somewhere to live and a retroactive conformance could be declared twice.
