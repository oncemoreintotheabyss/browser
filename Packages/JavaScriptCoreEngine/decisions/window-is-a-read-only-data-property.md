# `window` is a read-only data property

The standard's `window` is a [LegacyUnforgeable] getter, and `self` and `frames` are [Replaceable] getters.
Data properties behave the same for scripts that read them, and `window` cannot be reassigned or deleted; `self` and `frames` can be.
Getters come with the generated bindings (#420).
