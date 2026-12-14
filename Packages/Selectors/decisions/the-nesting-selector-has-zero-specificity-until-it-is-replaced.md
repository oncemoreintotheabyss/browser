# The nesting selector has zero specificity until it is replaced

CSS Nesting gives `&` the specificity of the parent rule's selector list, "or zero if no such selector list exists".
This package cannot see the parent rule, so `&` counts zero as parsed.
