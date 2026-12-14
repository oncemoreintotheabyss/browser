# `var()` is substituted at computed-value time, then the declaration is parsed again

A declaration containing `var()` keeps its component values (`DeclaredValue.unparsed`, with the shorthand it came from and which longhand it is).
Custom properties inherit as component values, are resolved with cycle detection (a cycle makes its members invalid, which is the guaranteed-invalid initial value), and a `var()` without a value falls back or makes the declaration invalid at computed-value time, which is `unset`.
Substitution works on component values, not on re-tokenized text: `var(--a)px` stays two values where a browser would re-tokenize into one dimension.
