# `var()` is substituted at computed-value time, then the declaration is parsed again

A declaration containing `var()` keeps its component values (`DeclaredValue.unparsed`, with the shorthand it came from and which longhand it is).
Custom properties inherit as component values, are resolved with cycle detection (a cycle makes its members invalid, which is the guaranteed-invalid initial value), and a `var()` without a value falls back or makes the declaration invalid at computed-value time, which is `unset`.
A declaration whose substitution is a CSS-wide keyword is substituted once more while the cascade chooses winners (`SubstitutedKeywords`), so that a rolling-back keyword rolls the cascade back and a custom property takes the keyword's meaning.
Only a declaration with a CSS-wide keyword among its own component values is, since a custom property's value is never a lone keyword; the custom properties it reads are those cascaded without such keywords, a pass made only for an element with such a declaration.
Substituting everything before the cascade was rejected: it would substitute every losing declaration too.
Substitution works on component values, not on re-tokenized text: `var(--a)px` stays two values where a browser would re-tokenize into one dimension.
