# RegExp modifiers are implemented

`(?ims-ims: ...)` is in the current specification text (RegularExpressionModifiers, 22.2.1, and UpdateModifiers, 22.2.2.7.4), and test262 tests it.
A modifiers group is a `group` node with its `JSRegExpModifiers`; `(?:` is the same production with none.
