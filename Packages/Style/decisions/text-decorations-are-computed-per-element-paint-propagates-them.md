# Text decorations are computed per element; Paint propagates them

`text-decoration-line`, `-style`, `-color`, `-thickness`, `text-underline-offset`, and the `text-decoration` shorthand (its four longhands; `text-underline-offset` is not one of them) are computed as each element declares them, with the thickness's and offset's percentages resolved against the element's font size, as CSS Text Decoration 4 computes them.
Which text a decoration is drawn under is Paint's, since it follows boxes.
The line keywords get their own `SpecifiedValue` case, `textDecorationLine`, as `list-style-type` did.
The user agent sheet has HTML's rules: links, `u`, and `ins` underlined, `s`, `strike`, and `del` struck through, `abbr[title]` with a dotted underline.
Not yet: `text-underline-position`, `text-decoration-skip-ink`, and `text-emphasis`.
