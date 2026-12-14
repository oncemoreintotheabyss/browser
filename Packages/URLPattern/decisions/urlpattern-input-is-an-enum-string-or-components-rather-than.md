# `URLPattern.Input` is an enum, `.string` or `.components`, rather than overloads of every method, so the bindings map the IDL's union onto one call

A component result's groups are an ordered list, not a dictionary, to keep the pattern's order, which JavaScript's record keeps too.
