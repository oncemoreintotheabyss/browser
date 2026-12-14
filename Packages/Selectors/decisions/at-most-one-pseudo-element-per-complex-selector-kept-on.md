# At most one pseudo-element per complex selector, kept on the `ComplexSelector`, not in a compound selector

The compound selectors then describe the originating element and nothing else, so matching never has to step around a pseudo-element, and Style reads one optional field.
Sub-pseudo-elements (`::before::marker`) are invalid, which section 3.6.4 allows for an implementation that does not support them.
Only user action pseudo-classes and logical combinations of them may follow a pseudo-element (section 3.6.3).
